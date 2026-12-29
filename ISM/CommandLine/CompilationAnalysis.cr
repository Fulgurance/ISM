class ISM::CommandLine

    alias Analysis = Core::Measurement::Default
    property candidatePolicy : String?
    property localRecipe : Tuple(String, String, String?)?
    property providerIds : Tuple(UInt32, UInt32)?

    private def describeSession(data)
        Core::Display.heading(text: data[:software])
        policyRow(label: "Session", value: data[:id], colour: PaintPolicy::Purple)
        puts "    Started         #{Time.unix_ms(data[:time])}"
        puts "    Operation       #{data[:mode]} (#{data[:backend]})"
        puts "    Pass            #{data[:pass]}"
        puts "    Options         #{data[:options].join(", ").presence || "None"}"
        policyRow(label: "Result", value: "#{data[:state]} (#{data[:completed]}/#{data[:expected]} builds)",
                  colour: data[:state] == Analysis::Complete ? PaintPolicy::Green : PaintPolicy::SoftRed)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def policyHistory(request)
        entries = Core::Measurement.history.select do |data|
            name = data[:software].downcase

            !request || name.includes?(request.downcase)
        end

        if entries.empty?
            puts Analysis::Missing
        end

        entries.each { |data| describeSession(data: data) }
    rescue failure
        ISM::Error.propagate(failure)
    end

    def generatePolicy(request, selection)
        local = @localRecipe
        directory = if local
                        local[0]
                    elsif !@providerIds && Dir.exists?(request)
                        File.realpath(request)
                    else
                        ISM::Option::Software::ShowPatches.resolve(request: request).mainDirectoryPath
                    end
        directory = File.expand_path(directory)
        file = File.join(directory, "Installer.cr")
        recipe = if local
                     local[1].lines
                 elsif File.info?(file, follow_symlinks: false)
                     PatchInformation.readRegular(path: file).lines
                 else
                     ISM::Option::Software::ShowPatches.resolve(request: request).languageInstaller || raise ArgumentError.new(Analysis::Missing)
                 end
        digest = Digest::SHA512.hexdigest(recipe.join('\n'))
        parent = File.dirname(directory)
        software = "@#{File.basename(File.dirname(parent))}:#{File.basename(parent)}-#{File.basename(directory)}"
        sessions = Core::Measurement.history.select do |data|
            data[:software] == software && data[:installer] == digest && data[:architecture] == Core::CallFilter::Default::Architecture &&
                data[:state] == Analysis::Complete && data[:mode] != Analysis::Test && (!selection || data[:id] == selection)
        end

        data = sessions.first? || raise ArgumentError.new(Analysis::Missing)

        describeSession(data: data)

        unless selection || confirmPolicy(text: "Use this session to generate the policy?")
            return
        end

        rows = Core::Measurement.evidence(data: data)
        output = Core::SystemCalls.generate(source: rows, digest: digest)
        name = Core::CallFilter::Default::FileName
        existing = File.join(directory, name)

        previous = if local
                       local[2]
                   elsif File.info?(existing, follow_symlinks: false)
                       PatchInformation.readRegular(path: existing)
                   end

        if previous
            comparePolicies(previous: previous, candidate: output)
        end

        if ids = @providerIds
            if LibC.setresuid(0, 0, 0).negative? || LibC.setresgid(ids[1], ids[1], ids[1]).negative? || LibC.setresuid(ids[0], ids[0], ids[0]).negative?
                raise IO::Error.new(Analysis::Invalid)
            end
        end

        saveCandidate(name: name, content: output)
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def comparePolicies(previous, candidate)
        before, after = [previous, candidate].map do |content|
            section = command = conditions = ""
            entries = Set(String).new

            content.each_line do |line|
                if line.blank?
                    next
                end

                if !line.starts_with?(' ')
                    section = line
                elsif line.starts_with?("    command: ")
                    command = line.strip
                    conditions = ""
                elsif line.starts_with?("    option: ") || line.starts_with?("    passes: ")
                    conditions += " " + line.strip
                elsif line.starts_with?("        ")
                    entries << "#{section} #{command}#{conditions} #{line.strip}"
                elsif line.ends_with?(':') && line.strip != "calls:"
                    conditions += " " + line.strip
                end
            end

            entries
        end

        Core::Display.heading(text: "Policy changes")

        if before == after
            puts "    No changes needed"
        end

        (after - before).each { |entry| puts Core::Display.safe(text: "    + #{entry}").colorize(Core::Colour::Default::Amber) }
        (before - after).each { |entry| puts Core::Display.safe(text: "    - #{entry}").colorize(Core::Colour::Default::SoftRed) }
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def saveCandidate(name, content)
        previous = File.info?(name, follow_symlinks: false)

        if previous
            unless previous.file?
                raise IO::Error.new(Analysis::Invalid)
            end

            unless confirmPolicy(text: "Replace the existing #{name}?")
                return
            end
        end

        File.tempfile("ism-policy", dir: ".") do |file|
            file.print(content)
            file.flush

            if previous
                unless File.info(name, follow_symlinks: false).same_file?(previous)
                    raise IO::Error.new(Analysis::Invalid)
                end

                File.rename(old_filename: file.path, new_filename: name)
            else
                File.link(file.path, name)
            end
        end

        puts "    Saved           #{File.expand_path(name)}"
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def analysisOptions(item, arguments)
        mode = ""
        fixed = Set(String).new
        pass = false

        arguments.each do |arg|
            key, delimiter, value = arg.partition('=')
            key = key.downcase

            if {Analysis::Each, Analysis::All}.includes?(key) && delimiter.empty? && mode.empty?
                mode = key
                next
            end

            option = item.options.find { |entry| entry.name.compare(value, case_insensitive: true) == 0 }

            unless option && !delimiter.empty? && {Analysis::Enable, Analysis::Disable}.includes?(key) && fixed.add?(option.name)
                raise ArgumentError.new(Analysis::Options)
            end

            if option.isPass
                if pass || key == Analysis::Disable
                    raise ArgumentError.new(Analysis::Options)
                end

                pass = true
            end

            if key == Analysis::Enable
                item.enableOption(optionName: option.name)
            else
                item.disableOption(optionName: option.name)
            end
        end

        item.optionGroups.each do |group|
            if group.options.none? { |name| item.option(optionName: name) || fixed.includes?(name) } && !group.defaultOption.empty?
                item.enableOption(optionName: group.defaultOption)
            end
        end

        if item.options.any? { |entry| !entry.isPass && fixed.includes?(entry.name) && (!mode.empty? || entry.active != arguments.any? { |arg| arg.downcase == "withoption=#{entry.name.downcase}" }) }
            raise ArgumentError.new(Analysis::Options)
        end

        mode
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def validSelection(item)
        item.optionGroups.all? do |group|
            count = group.options.count { |name| item.option(optionName: name) }

            count >= group.minimum && count <= (group.maximum || group.options.size)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # Enumerate only valid group selections, even for a large exclusive group.
    private def combinations(item, groups, index, visit)
        if index == groups.size
            visit.call(item.clone)
            return
        end

        members, minimum, maximum = groups[index]

        minimum.upto(maximum) do |size|
            members.each_combination(size) do |selected|
                members.each { |entry| entry.active = selected.includes?(entry) }
                combinations(item: item, groups: groups, index: index + 1, visit: visit)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def variants(item, mode, &visit : Software::Information ->)
        names = item.options.reject(&.isPass).map(&.name)

        if mode == Analysis::All
            copy = item.clone
            groups = copy.optionGroups.map do |group|
                members = copy.options.select { |entry| group.options.includes?(entry.name) }

                names -= group.options
                {members, group.minimum, group.maximum || members.size}
            end

            names.each do |name|
                groups << {[copy.options.find! { |entry| entry.name == name }], 0, 1}
            end

            combinations(item: copy, groups: groups, index: 0, visit: visit)
        else
            if validSelection(item: item)
                visit.call(item.clone)
            end

            if mode == Analysis::Each
                names.each do |name|
                    variant = item.clone

                    if variant.option(optionName: name)
                        variant.disableOption(optionName: name)
                    else
                        variant.enableOption(optionName: name)
                    end

                    if validSelection(item: variant)
                        visit.call(variant)
                    end
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def variantCount(item, mode)
        if mode != Analysis::All
            count = 0_i64

            variants(item: item, mode: mode) { |_| count += 1 }
            return count
        end

        names = item.options.reject(&.isPass).map(&.name).to_set
        count = 1_i64

        item.optionGroups.each do |group|
            choices = 0_i64
            size = group.options.size
            coefficient = 1_i64

            group.options.each do |name|
                unless names.delete(name)
                    raise ArgumentError.new(Analysis::Options)
                end
            end

            (0..(group.maximum || size)).each do |k|
                if k >= group.minimum && k <= (group.maximum || size)
                    choices += coefficient
                end

                if k < (group.maximum || size)
                    coefficient = (coefficient.to_i128 * (size - k) // (k + 1)).to_i64
                end
            end

            count *= choices
        end

        names.size.times { count *= 2 }
        count
    rescue overflow : OverflowError
        raise IO::Error.new("The build count exceeds the supported range", cause: overflow)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def analyseCompilation(testing)
        item = ISM::Option::Software::ShowPatches.resolve(request: ARGV[2]).clone
        args = ARGV.skip(3)

        if @candidatePolicy
            args.shift
        end

        mode = analysisOptions(item: item, arguments: args)
        count = variantCount(item: item, mode: mode)

        if count.zero?
            raise ArgumentError.new(Analysis::NoBuild)
        end

        Core::Display.heading(text: testing ? "Compilation policy test" : "Compilation policy detection")
        puts "    Software        #{item.colouredFullVersionName}"
        if !mode.empty?
            policyRow(label: "Scope", value: mode == Analysis::All ? "All compatible combinations" : "Each option")
            policyRow(label: "Combinations", value: count.to_s, colour: PaintPolicy::Amber)
        end

        policyRow(label: "Total builds", value: count.to_s, colour: PaintPolicy::Amber)

        unless mode.empty? || confirmPolicy(text: "Start all #{count} builds?")
            return
        end

        runAnalysis(item: item, mode: mode, testing: testing, count: count)
    rescue failure
        ISM::Error.propagate(failure)
    end

end

class ISM::CommandLine

    private def runAnalysis(item, mode, testing, count)
        required = Core::Security::Policy::Default::Required
        individual = testing ? required : AnalysisOff

        if item.declarative? || !Core::Worker.available? || !Core::CallFilter.available? ||
           !File::Info.executable?(Tools::Limiter) || !Core::TaskWorkspace.cleanupUtility?
            raise IO::Error.new(Analysis::Unsupported)
        end

        Core::Security.runAsSuperUser(propagate: true) do
            Software::Accounts.new(name: Default::Name, user: true, root: "/").verifyService
        end

        Core::Worker.identities
        setBuildControls(filesystem: required, processes: required, limits: required, filtering: required,
                         individual: individual, restrictions: individual, measurement: required,
                         backend: Core::Measurement.resolve(state: required))
        buildSettings.networkIsolation = required
        analyseInstallers(plan: [item])

        lines, _ = @analysedInstallers[{item.port, item.name, item.version}]
        recipe = lines.join('\n')
        tree = Crystal::Parser.parse(recipe).as(Crystal::ClassDef)
        plan = InstallerAnalyser::WorkerPlan.new

        unless InstallerAnalyser::Default::Parents.includes?(tree.superclass.to_s)
            raise ArgumentError.new(Analysis::Unsupported)
        end

        tree.accept(plan)

        digest = Digest::SHA512.hexdigest(recipe)
        constructor = tree.superclass.to_s
        recipe = recipe.sub(/^([ \t]*class[ \t]+Target[ \t]*<[ \t]*)ISM::[A-Za-z:]+/) { |header| header.sub(constructor, "ISM::Software") }
        kind = testing ? Analysis::Test : Analysis::Detection
        id = Core::Measurement.beginSession(info: item, digest: digest, backend: measurementBackend, mode: kind, expected: count)
        success = false

        begin
            policyRow(label: "Session", value: id, colour: PaintPolicy::Purple)

            index = 0_i64

            variants(item: item, mode: mode) do |variant|
                index += 1
                variant.compilationGrants = ""

                if testing
                    grants = Core::CallFilter.selection(software: variant, installer: lines.join('\n'), restrict: true, candidate: @candidatePolicy)

                    unless grants && !grants.empty?
                        raise ArgumentError.new(Core::CallFilter::Default::Invalid % variant.fullVersionName)
                    end

                    variant.compilationGrants = grants.to_json
                end

                puts "    Build           #{index}/#{count}  #{variant.options.select(&.active).map(&.name).join(", ")}"
                verifyAllowed(software: variant)
                resolveBuildEnvironment(consumer: variant)
                analyseBuild(constructor: constructor, item: variant, digest: digest, recipe: recipe, permissions: plan.permissions.to_json)
                Core::Measurement.completeBuild
            end

            success = true
        ensure
            Core::Measurement.finishSession(success: success)
        end

        puts "    Completed       #{id}  (no software installed)"
    rescue failure
        ISM::Error.propagate(failure)
    end

    AnalysisOff = Core::Security::Policy::Default::Off

    private def analyseBuild(constructor, item, digest, recipe, permissions)
        @sourceQueue.clear
        @sourceKeys.clear
        @sourceReceipts.clear
        @sourcesReady = false

        Integrity.withDependencySession do |dependencySession|
            session = dependencySession || raise IO::Error.new(Tools::MissingView)

            prepareDependencyView(session: session, consumer: item)

            path = session.view || raise IO::Error.new(Tools::MissingView)

            collectSources(plan: [item])
            prepareSources

            workspace = Core::TaskWorkspace.create

            begin
                target = case constructor
                         when "ISM::Software"
                             Software.new(informationPath: item.filePath)
                         when "ISM::LanguagePackage::Python"
                             LanguagePackage::Python.new(informationPath: item.filePath)
                         when "ISM::LanguagePackage::Perl"
                             LanguagePackage::Perl.new(informationPath: item.filePath)
                         when "ISM::LanguagePackage::PipBootstrap"
                             LanguagePackage::PipBootstrap.new(informationPath: item.filePath)
                         when "ISM::PackagedSoftware"
                             PackagedSoftware.new(informationPath: item.filePath)
                         when "ISM::PackagedFirmware"
                             PackagedFirmware.new(informationPath: item.filePath)
                         when "ISM::SemiVirtualSoftware"
                             SemiVirtualSoftware.new(informationPath: item.filePath)
                         else
                             raise ArgumentError.new(Analysis::Unsupported)
                         end
                target.information = item
                target.analysisRoot = workspace.build
                target.measurementRecipe = digest

                Dir.mkdir(path: target.hostWorkspacePath, mode: 0o700)
                Dir.mkdir(path: target.stagingPathNoChroot, mode: 0o700)
                sourceEvidence(software: item).each { |name, hash| target.sourceDigests[name] = hash }

                @analysisView = Core::Security.runAsSuperUser(propagate: true) { File.open(filename: path) }
                worker = Core::Worker.new(recipe: recipe, compiler: Core::Worker.compilerIdentity, permissions: permissions)

                worker.start
                worker.ready
                target.setup
                target.stageSources
                target.check
                target.unpackSources
                target.patch
                beginBuildEnvironment(software: item)

                begin
                    Tools::Phases.each_with_index do |phase, i|
                        policyRow(label: "Phase", value: phase, colour: PaintPolicy::Green)

                        target.withToolPhase(phase: Software::LocalTools::Default::Phases[i]) do
                            worker.run(target: target, phase: phase)

                            if phase == Tools::Phases.last
                                target.stageServices
                            end
                        end
                    end
                ensure
                    endBuildEnvironment
                end

                inspectStage(target: target)
            ensure
                @analysisView.try(&.close)
                @analysisView = nil

                begin
                    worker.try(&.close)
                ensure
                    workspace.close
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def inspectStage(target)
        root = target.stagingPathNoChroot
        map = target.information.securityMap
        paths = [root]
        links = Hash(String, String).new
        policies = Hash(String, Set(String)).new
        seen = Set(String).new
        declared = Software::Configuration::Lifecycle.declared(software: target.information)
        total = 0
        violations = 0

        while directory = paths.pop?
            Dir.children(directory).each do |name|
                file = File.join(directory, name)
                info = File.info(path: file, follow_symlinks: false)
                relative = file.lchop(root)
                prefix = target.targetPath.rstrip('/')

                if !prefix.empty? && (prefix == relative || prefix.starts_with?(relative + "/")) && info.directory?
                    paths << file
                    next
                end

                if !relative.starts_with?(prefix + "/")
                    raise IO::Error.new(Analysis::Invalid)
                end

                relative = relative.lchop(prefix)
                label = Core::Display.safe(text: relative)
                total += 1

                captured = Integrity.capture(logical: relative, path: file, links: links) || raise IO::Error.new(Analysis::Invalid)

                seen << relative

                if info.symlink?
                    puts "    Link            #{label} -> #{Core::Display.safe(text: File.readlink(file))}"
                    next
                end

                if info.directory?
                    paths << file
                elsif !info.file?
                    violations += 1
                    puts "    Unexpected      #{label}"
                    next
                end

                rule = map.descriptor(path: relative, realPath: file)
                mode = info.permissions.value
                attributes = captured.attributes.split(',', remove_empty: true).map { |entry| String.new(entry.partition('=').first.hexbytes) }
                privileged = attributes.includes?("security.capability") || mode & 0o6000 != 0
                permissions = rule.mode.to_i(8)

                if inode = links[relative]?
                    group = policies[inode] ||= Set(String).new

                    group << {rule.user, rule.group, rule.mode, rule.capabilities, rule.acl.toData, rule.selinux.toData}.to_json
                end

                if privileged || info.owner_id != Core::Security::Default::Id.to_s
                    violations += 1
                    puts "    Violation       #{label} (unexpected privilege or owner)"
                elsif !attributes.empty? || rule.capabilities.presence || !rule.acl.permissions.empty? ||
                      relative.starts_with?("/etc/") || mode & 0o002 != 0 || permissions & 0o6000 != 0 || mode != permissions
                    puts "    Review          #{label}  #{mode.to_s(8)} -> #{rule.user}:#{rule.group} #{rule.mode}"

                    unless attributes.empty?
                        puts "                    #{Core::Display.safe(text: attributes.join(", "))}"
                    end
                end
            end
        end

        links.group_by { |_, inode| inode }.each do |inode, members|
            paths = members.map(&.first)

            if policies[inode].size > 1
                violations += 1
                puts "    Conflicting hard-link permissions"
            end

            puts "    Hard links      #{Core::Display.safe(text: paths.join(", "))}"
        end

        declared.each do |path|
            unless seen.includes?(path)
                puts "    Missing configuration default    #{Core::Display.safe(text: path)}"
            end
        end

        map.descriptors.each do |rule|
            if path = map.exactTarget(entry: rule)
                unless seen.includes?(path)
                    puts "    Unmatched rule  #{Core::Display.safe(text: path)}"
                end
            end
        end

        policyRow(label: "Staged entries", value: total.to_s, colour: PaintPolicy::Green)

        if violations > 0
            raise IO::Error.new("Staged filesystem violations: #{violations}")
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
