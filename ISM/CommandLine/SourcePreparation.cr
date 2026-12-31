class ISM::CommandLine

    alias SourceDefaults = Mirror::Default
    alias SourceRequest = Tuple(String, String, String)
    @sourceQueue = Hash(String, Set(SourceRequest)).new
    @sourceReceipts = Hash(String, Hash(String, String)).new
    @sourceKeys = Hash(String, String).new
    @sourceHost = String.new
    @sourcesReady = false

    def collectSources(plan)
        plan.each do |item|
            selected = Mirror.selection(software: item)

            if item.declarative? || (!item.languageClass && SourceDefaults::SourceFree.matches?(PatchInformation.readRegular(path: item.requireFilePath)))
                unless selected.empty?
                    raise ArgumentError.new(SourceDefaults::Invalid % item.fullVersionName)
                end

                next
            end

            key = item.sourcesPublicKeyLink
            @sourceKeys[item.fullVersionName] = key
            queue = @sourceQueue[key] ||= Set(SourceRequest).new

            queue << {SourceDefaults::Main, item.archiveName, "#{item.fullName}=#{item.version}"}

            selected.each_key do |name|
                candidates = @softwares.flat_map(&.versions).select { |entry| entry.archiveName == name }
                owner = SourceDefaults::Standalone

                if candidates.size > 1
                    raise ArgumentError.new(SourceDefaults::Invalid % name)
                end

                if source = candidates.first?
                    unless source.sourcesPublicKeyLink == key
                        raise ArgumentError.new(SourceDefaults::Invalid % name)
                    end

                    approveAddition(software: source, review: @securityAssessment)

                    owner = "#{source.fullName}=#{source.version}"
                end

                queue << {SourceDefaults::Extra, name, owner}
            end
        end

        unless @sourceQueue.empty?
            root = @planningRoot ? "/" : @hostSettings.targetPath
            mirror = @hostSettings.defaultMirror(forTarget: false)
            @sourceHost = Mirror.hostname(codeName: mirror, root: root)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # The downloader inherits operation locks before the installation runtime starts.
    private def withSourceSupervision(&)
        if @supervisingInstallation
            return yield
        end

        superviseInstallation(enabled: true)

        begin
            yield
        ensure
            begin
                Core::InstallationChildren.stop
            ensure
                superviseInstallation(enabled: false)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def prepareSources
        if @sourcesReady || @sourceQueue.empty?
            return
        end

        Core::Notification.runningProcess(SourceDefaults::Preparing)

        @sourceQueue.each do |key, queue|
            request = {@sourceHost, key, @hostSettings.catalogueFreshness, queue.to_a}
            output = IO::Memory.new
            diagnostics = IO::Memory.new

            Core::Security.runAsSuperUser(propagate: true) do
                status = withSourceSupervision do
                    ISM::Log.run(command: SourceDefaults::Python, args: SourceDefaults::Interpreter,
                        input: IO::Memory.new(request.to_json), output: output, error: diagnostics, clear_env: true, chdir: "/")
                end

                unless status.success?
                    raise IO::Error.new("#{SourceDefaults::Failed} — #{Core::Display.safe(text: diagnostics.to_s.strip)}")
                end
            end

            unless diagnostics.empty?
                puts Core::Display.safe(text: diagnostics.to_s.strip).colorize(Core::Colour::Default::Amber)
            end

            rows = Array(Array(String)).from_json(output.to_s)
            receipts = @sourceReceipts[key] = Hash(String, String).new

            unless rows.size == queue.size
                raise IO::Error.new(SourceDefaults::Failed)
            end

            rows.each_with_index do |row, index|
                _, file, owner = request[3][index]

                unless row.size == 3 && row[0] == file && row[1] == owner && SourceDefaults::DigestPattern.matches?(row[2])
                    raise IO::Error.new(SourceDefaults::Invalid % file)
                end

                receipts[file] = row[2]
            end
        end

        @sourcesReady = true
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def sourceEvidence(software)
        evidence = Hash(String, String).new
        key = @sourceKeys[software.fullVersionName]?

        if key
            receipts = @sourceReceipts[key]

            ([software.archiveName] + Mirror.selection(software: software).keys).each do |name|
                evidence[name] = receipts[name]
            end
        end

        evidence
    rescue failure
        ISM::Error.propagate(failure)
    end
end
