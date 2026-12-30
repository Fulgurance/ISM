module ISM

    class CommandLine

        alias TargetDefaults = Storage::Default
        alias TargetRegistry = Storage::Registry

        private def targetMounted?
            target = TargetRegistry.root

            target == "/" || (Dir.exists?(target) && Storage::Discovery.mounts(root: target).has_key?("/"))
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def currentTargetSettings
            if TargetRegistry.pending || !targetMounted?
                return Settings.new
            end

            TargetRegistry.verify
            path = File.join(TargetRegistry.root, Settings::Default::SettingsFilePath)

            if File.exists?(path) && File.realpath(path) != path
                raise ArgumentError.new(TargetDefaults::Unsafe)
            end

            Settings.loadConfiguration(path: path, createMissing: false)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def pendingSettings(target)
            TargetRegistry.read(target: target, name: TargetDefaults::Draft)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def readDraft(fields)
            settings = Settings.fromData(content: fields[TargetDefaults::DraftBody], source: TargetDefaults::Draft)

            unless settings.targetPath == "/" && Settings::Default::BuildJobsFilter.matches?(settings.buildJobs)
                raise ArgumentError.new(TargetDefaults::Edited)
            end

            Core::Parallelism.validate(settings: settings)
            Core::Security::Policy.validate(settings: settings)
            settings
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def configureTarget(option)
            target = TargetRegistry.root

            if target == "/"
                raise ArgumentError.new(Settings::Default::ErrorTargetPathNotSetText)
            end

            previous = pendingSettings(target: target)
            baseline = previous.try { |record| record[TargetDefaults::Baseline] } || currentTargetSettings.toData
            @requestedTargetSettings = previous ? readDraft(fields: previous) : Settings.fromData(content: baseline, source: TargetDefaults::Draft)
            before = @requestedTargetSettings.not_nil!.toData

            executeOption(option: option)
            body = @requestedTargetSettings.not_nil!.toData

            if before == body
                return
            end

            if baseline == body
                TargetRegistry.remove(target: target, name: TargetDefaults::Draft)
                puts Core::Security::Policy::Default::Cancelled
                return
            end

            registration = TargetRegistry.registration(target: target)

            if previous && previous[TargetDefaults::Registration] != registration
                raise ArgumentError.new(TargetDefaults::RegistrationChanged)
            end

            fields = {TargetDefaults::DraftBody => body, TargetDefaults::Baseline => baseline, TargetDefaults::Registration => registration}

            readDraft(fields: fields)
            TargetRegistry.save(target: target, name: TargetDefaults::Draft, fields: fields)
            puts Core::Interface.hint(text: TargetDefaults::Saved, colour: Core::Colour::Default::Amber)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def showDraft(fields, summary = false, resolving = false)
            baseline = fields[TargetDefaults::Baseline].lines
            lines = readDraft(fields: fields).toData.lines

            if summary
                lines = lines.reverse
            elsif !resolving
                Core::Display.heading(text: TargetDefaults::Requested)
            end

            lines.each do |line|
                if Core::Security::Policy::Default::Fields.includes?(line.strip.partition(':').first)
                    next
                end

                unless baseline.includes?(line)
                    label, _, value = line.strip.partition(':')
                    span = summary ? Component::Registry::Default::PlanWidth : Core::Interface::Default::LabelWidth
                    colour = resolving ? Core::Colour::Default::Amber : Core::Colour::Default::Green

                    Core::Interface.field(label: label.underscore.tr("_", " ").capitalize, value: Storage::View.safe(value: value.strip), colour: colour, span: span)
                end
            end

            before = Settings.fromData(content: fields[TargetDefaults::Baseline], source: TargetDefaults::Draft)

            unless securityChanges(before: before, after: readDraft(fields: fields), host: false)
                securitySummary
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        # A manually registered disk may have a root-owned, empty filesystem.
        # Bootstrap roots already writable by the service use the ordinary path.
        private def prepareSettingsDirectory(target, directory)
            if File.info?(path: directory, follow_symlinks: false) || File.dirname(target) != TargetDefaults::Parent
                return
            end

            unless Storage::Target.protected?(info: File.info(path: target, follow_symlinks: false)) &&
                   Storage::Target.protected?(info: File.info(path: TargetDefaults::Parent, follow_symlinks: false)) &&
                   TargetRegistry.read(target: target, name: TargetDefaults::ActiveFile).try(&.has_key?("/"))
                return
            end

            runtime = File.dirname(directory)
            parent = File.dirname(runtime)
            service = Core::Security::Default::Id

            Core::Security.runAsSuperUser(propagate: true) do
                TargetRegistry.verify(target: target)

                [parent, runtime, directory].each do |path|
                    if info = File.info?(path: path, follow_symlinks: false)
                        if info.directory? && info.owner_id == service.to_s
                            break
                        end

                        unless Storage::Target.protected?(info: info)
                            raise ArgumentError.new(TargetDefaults::Unsafe)
                        end
                    else
                        Dir.mkdir(path: path, mode: TargetDefaults::Mode.to_i)

                        if path == directory
                            File.chown(path: path, uid: service, gid: service, follow_symlinks: false)
                        end
                    end
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def applyDraft(target, fields)
            TargetRegistry.verify(target: target)

            unless pendingSettings(target: target) == fields && currentTargetSettings.toData == fields[TargetDefaults::Baseline]
                raise ArgumentError.new(TargetDefaults::Edited)
            end

            directory = File.join(target, Path::SettingsDirectory).rstrip('/')
            path = File.join(directory, Filename::Settings)

            prepareSettingsDirectory(target: target, directory: directory)
            ensureTargetDirectory(path: directory)

            unless File.realpath(directory) == directory && (!File.exists?(path) || File.realpath(path) == path)
                raise ArgumentError.new(TargetDefaults::Unsafe)
            end

            Core::OperationGuard.publishConfiguration(path: path, configuration: readDraft(fields: fields))
            TargetRegistry.remove(target: target, name: TargetDefaults::Draft)
            @requestedTargetSettings = nil
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def targetQuery(option)
            target = TargetRegistry.root

            case option
            when ISM::Option::Settings::Show
                if target != "/"
                    fields = pendingSettings(target: target)
                    @requestedTargetSettings = fields ? readDraft(fields: fields) : currentTargetSettings
                    executeOption(option: option)

                    if fields
                        showDraft(fields: fields)
                    end

                    return true
                end
            when ISM::Option::Plan::Show
                proposal = TargetRegistry.pending
                fields = pendingSettings(target: target)

                if target != "/" && (proposal || !targetMounted?)
                    root = profileRoot(target: target)
                    ports = profileEntries(root: root, directory: Path::PortsDirectory)
                    selections = profileEntries(root: root, directory: Path::SettingsComponentsDirectory)

                    if !ports.empty? || !selections.empty?
                        useProfile(target: target, create: false)
                        loadSoftwareDatabase
                    end

                    if fields && !ports.empty?
                        showSecurityProviders(settings: readDraft(fields: fields))
                    end

                    showTargetSummary(target: target, fields: fields, proposal: proposal, count: ports.size)
                    @registry.showPlan(requests: [] of String, summary: true, pendingTarget: !!proposal || !!fields || !ports.empty? || !selections.empty?)
                    return true
                end

                if fields && (!Dir.exists?(File.join(target, Path::SoftwaresDirectory)) || Dir.empty?(File.join(target, Path::SoftwaresDirectory)))
                    showTargetSummary(target: target, fields: fields)
                    @registry.showPlan(requests: [] of String, summary: true, pendingTarget: true)
                    return true
                end
            when ISM::Option::Software::Search, ISM::Option::Software::Show, ISM::Option::Software::ShowPatches,
                 ISM::Option::Software::ShowSecurityMap, ISM::Option::Component::Show, ISM::Option::Component::Search,
                 ISM::Option::Implementation::Show, ISM::Option::Port::Search,
                 ISM::Option::Security::Syscall::Search, ISM::Option::Security::Syscall::Show
                if offlineTarget?
                    useProfile(target: target, create: false)
                end
            end

            false
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def targetCommand(option)
            if {ISM::Option::Settings::Default::LongText, ISM::Option::Settings::Default::ShortText}.includes?(ARGV.first?)
                case ARGV[1]?
                when ISM::Option::Settings::Host::Default::LongText, ISM::Option::Settings::Host::Default::ShortText
                    executeOption(option: option)
                    return true
                when ISM::Option::Settings::Target::Default::LongText, ISM::Option::Settings::Target::Default::ShortText
                    configureTarget(option: option)
                    return true
                end
            end

            target = TargetRegistry.root

            case option
            when ISM::Option::Plan::Clean
                if target != "/" && !targetMounted? && !TargetRegistry.read(target: target, name: TargetDefaults::ActiveFile)
                    Core::Notification.noCleaningRequired
                    return true
                end
            when ISM::Option::Plan::Resolve
                if Storage::Transaction.reviewRecovery(target: target)
                    return true
                end

                if !TargetRegistry.pending && (target == "/" || targetMounted?)
                    Storage::Registry.verify(target: target)
                    recoverIntegrity
                end

                if target != "/" && (TargetRegistry.pending || pendingSettings(target: target) || profilePending?(target: target))
                    return resolveTarget(target: target)
                end
            when ISM::Option::Port::Open, ISM::Option::Port::Close, ISM::Option::Port::Synchronize,
                 ISM::Option::Component::Enable, ISM::Option::Component::Disable, ISM::Option::Component::SetDefault, ISM::Option::Component::SetupAll
                if offlineTarget?
                    useProfile(target: target, create: true)

                    case option
                    when ISM::Option::Port::Open, ISM::Option::Port::Close, ISM::Option::Port::Synchronize
                        loadPortsDatabase
                    else
                        requirePorts
                        loadSoftwareDatabase
                    end

                    executeOption(option: option)
                    return true
                end
            end

            false
        rescue failure
            ISM::Error.propagate(failure)
        end

        @preparedCatalogue = String.new
        @preparedSelections = Hash(String, Array(String)).new
        @preparedFiles = Hash(String, String).new
        @preparedHost : String?
        @preparedSettings : String?
        @preparedTarget : String?
        @preparedLayers = Hash(String, String).new

        # Match the file modes retained by copyProfile. Empty transfer directories
        # may be created by target initialisation instead of the transfer.
        private def profileDigest(path : String) : String
            info = File.info(path: path, follow_symlinks: false)

            if info.file?
                return {info.permissions.value & TargetDefaults::Mode, Digest::SHA256.new.file(path).hexfinal}.to_json
            end

            unless info.directory?
                raise ArgumentError.new(TargetDefaults::Unsafe)
            end

            entries = Dir.children(path).sort.map do |entry|
                {entry, profileDigest(path: File.join(path, entry))}
            end

            Digest::SHA256.hexdigest(entries.to_json)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def profileEvidence(root : String)
            files = Hash(String, String).new

            TargetDefaults::TransferDirectories.each do |directory|
                path = File.join(root, directory).rstrip('/')

                if File.info?(path, follow_symlinks: false)
                    files[directory] = profileDigest(path: path)
                else
                    files[directory] = Digest::SHA256.hexdigest(([] of String).to_json)
                end
            end

            trust = File.join(File.dirname(Settings.filePath), Core::Security::Assessment::Default::TrustFile)

            if File.info?(trust, follow_symlinks: false)
                files[trust] = profileDigest(path: trust)
            end

            files
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def verifyProfileEvidence(root : String)
            actual = profileEvidence(root: root)

            (@preparedFiles.keys | actual.keys).each do |directory|
                unless @preparedFiles[directory]? == actual[directory]?
                    raise ArgumentError.new(TargetDefaults::ProfileChanged % directory)
                end
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        def verifyPendingProfile
            if @preparedPlan
                target = TargetRegistry.root

                unless target == @preparedTarget && Settings.loadConfiguration(createMissing: false).toData == @preparedHost
                    raise ArgumentError.new(TargetDefaults::Edited)
                end

                draft = pendingSettings(target: target)
                requested = draft ? readDraft(fields: draft) : Settings.new

                unless requested.toData == @preparedSettings
                    raise ArgumentError.new(TargetDefaults::Edited)
                end

                verifyProfileEvidence(root: profileRoot(target: target))
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def verifyPreparedPlan
            target = TargetRegistry.root

            TargetRegistry.verify(target: target)

            unless target == @preparedTarget && @hostSettings.toData == @preparedHost && currentTargetSettings.toData == @preparedSettings
                raise ArgumentError.new(TargetDefaults::Edited)
            end

            unless @installedSoftwares.empty?
                raise ArgumentError.new(TargetDefaults::TargetInventoryChanged)
            end

            verifyProfileEvidence(root: target)

            current = reviewedSelections

            unless catalogueGeneration == @preparedCatalogue && current == @preparedSelections && TargetRegistry.read(target: target, name: TargetDefaults::Layers) == @preparedLayers
                raise ArgumentError.new(TargetDefaults::ChoicesChanged)
            end

            @securityAssessment.try &.useTransferredProfile(root: @hostSettings.targetPath)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def reviewedSelections
            # Mount order may differ from partition order. Preserve every other component's default.
            current = @registry.desired
            key = TargetDefaults::FSKey

            if filesystems = current[key]?
                current[key] = filesystems.sort
            end

            current
        rescue failure
            ISM::Error.propagate(failure)
        end

        @resolutionDraft : Hash(String, String)?

        private def offlineTarget?
            TargetRegistry.root != "/" && (!!TargetRegistry.pending || !targetMounted?)
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def profileRoot(target)
            File.join(File.dirname(Settings.filePath), TargetDefaults::Targets, Digest::SHA256.hexdigest(target)) + "/"
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def profileEntries(root, directory)
            path = File.join(root, directory)

            if Dir.exists?(path)
                return Dir.children(path).select { |name| name.ends_with?(".inf") }.sort
            end

            [] of String
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def profilePending?(target)
            root = profileRoot(target: target)

            !profileEntries(root: root, directory: Path::PortsDirectory).empty? || !profileEntries(root: root, directory: Path::SettingsComponentsDirectory).empty?
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def showTargetSummary(target, fields, proposal = nil, count = 0)
            span = Component::Registry::Default::PlanWidth

            puts Component::Registry::Default::Title.colorize(Core::Colour::Default::Green)
            puts
            Core::Interface.field(label: Component::Registry::Default::PlanTarget, value: Core::Display.safe(text: target), colour: Core::Colour::Default::Purple, span: span)

            if fields
                showDraft(fields: fields, summary: true)
            end

            if count > 0
                Core::Interface.field(label: Component::Registry::Default::PlanPorts, value: Component::Registry::Default::PortCount % count, colour: Core::Colour::Default::Green, span: span)
            end

            unless fields
                securitySummary
            end

            if proposal
                Storage::View.planSummary(fields: proposal, span: span)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def showPendingChanges(fields, count)
            other = fields.try do |record|
                baseline = record[TargetDefaults::Baseline].lines

                readDraft(fields: record).toData.lines.any? do |line|
                    !baseline.includes?(line) && !Core::Security::Policy::Default::Fields.includes?(line.strip.partition(':').first)
                end
            end

            if other || count > 0
                Core::Display.heading(text: TargetDefaults::PendingChanges)
            end

            if fields
                showDraft(fields: fields, resolving: true)
            end

            if count > 0
                Core::Interface.field(label: Component::Registry::Default::PlanPorts,
                                      value: TargetDefaults::PendingPortCount % count,
                                      colour: Core::Colour::Default::Amber)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def useProfile(target, create)
            root = profileRoot(target: target)
            draft = pendingSettings(target: target)

            if create
                Settings.loadConfiguration
                TargetDefaults::ProfileDirectories.each do |directory|
                    path = File.join(root, directory).rstrip('/')
                    Dir.mkdir_p(path: path, mode: TargetDefaults::PrivateMode)

                    unless File.realpath(path) == path && File.info(path).owner_id == LibC.geteuid.to_s
                        raise ArgumentError.new(TargetDefaults::Unsafe)
                    end
                end
            end

            @planningRoot = target
            @hostSettings = @hostSettings.forPlanning(root: root)
            @requestedTargetSettings = draft ? readDraft(fields: draft) : Settings.new
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def ensureTargetDirectory(path)
            unless File.info?(path, follow_symlinks: false)
                ensureTargetDirectory(path: File.dirname(path))
                Dir.mkdir(path: path)
            end

            unless Dir.exists?(path) && File.realpath(path) == path
                raise ArgumentError.new(TargetDefaults::Unsafe)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def copyProfile(source, destination)
            information = File.info(source, follow_symlinks: false)

            if information.directory?
                Dir.mkdir(path: destination)

                Dir.each_child(source) do |entry|
                    copyProfile(source: File.join(source, entry), destination: File.join(destination, entry))
                end
            elsif information.file?
                FileUtils.cp(src_path: source, dest: destination)
                File.chmod(destination, information.permissions.value & TargetDefaults::Mode)
            else
                raise ArgumentError.new(TargetDefaults::Unsafe)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def transferProfile(target)
            root = profileRoot(target: target)

            TargetRegistry.verify(target: target)

            TargetDefaults::TransferDirectories.each do |directory|
                source = File.join(root, directory).rstrip('/')
                destination = File.join(target, directory).rstrip('/')

                unless Dir.exists?(source) && !Dir.empty?(source)
                    next
                end

                parent = File.dirname(destination)

                ensureTargetDirectory(path: parent)

                unless File.realpath(parent) == parent && File.realpath(source) == source && !File.info?(destination, follow_symlinks: false)
                    raise ArgumentError.new(TargetDefaults::Unsafe)
                end

                temporary = File.join(parent, ".#{Random::Secure.hex(16)}")

                copyProfile(source: source, destination: temporary)
                File.rename(temporary, destination)
            end

            FileUtils.rm_r(path: root.rstrip('/'))
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def showTargetReview(review)
            showPendingChanges(fields: review[:fields], count: review[:count])

            unless review[:fields]
                securitySummary
            end

            Storage::Transaction.review(target: review[:target], disk: review[:disk], layout: review[:layout])
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def resolveTarget(target)
            fields = pendingSettings(target: target)
            proposal = TargetRegistry.pending
            root = profileRoot(target: target)
            count = profileEntries(root: root, directory: Path::PortsDirectory).size
            securityTools = fields && !Core::Security::Resolution.requirements(settings: readDraft(fields: fields)).empty?
            components = !profileEntries(root: root, directory: Path::SettingsComponentsDirectory).empty?
            profile = count > 0 || components

            unless proposal
                showPendingChanges(fields: fields, count: count)
            end

            if fields
                unless TargetRegistry.registration(target: target) == fields[TargetDefaults::Registration] && currentTargetSettings.toData == fields[TargetDefaults::Baseline]
                    raise ArgumentError.new(TargetDefaults::Edited)
                end
            end

            if profile && !proposal
                raise ArgumentError.new(TargetDefaults::NoTarget)
            end

            if proposal
                confirmed = Storage::Transaction.resolve(proposal: proposal) do |disk, layout|
                    review = {fields: fields, count: count, target: target, disk: disk, layout: layout}

                    if components || securityTools
                        @preparedHost = @hostSettings.toData
                        @preparedTarget = target
                        @preparedLayers = Storage::Requirements.layers(layout: layout)

                        useProfile(target: target, create: true)
                        requirePorts

                        @preparedSettings = @hostSettings.targetSettings.toData
                        @preparedFiles = profileEvidence(root: root)

                        loadSoftwareDatabase
                        resolvePlan(update: false, targetReview: review)

                        @planningRoot = nil
                        @hostSettings = Settings.loadConfiguration(createMissing: false)
                        @requestedTargetSettings = nil

                        @ports.clear
                    else
                        showTargetReview(review: review)
                    end
                end

                unless confirmed
                    return true
                end
            else
                TargetRegistry.verify(target: target)
                if securityTools && !Dir.exists?(File.join(target, Path::SoftwaresDirectory))
                    raise ArgumentError.new(Component::Registry::Default::NoPorts)
                end

                if fields && Dir.exists?(File.join(target, Path::SoftwaresDirectory))
                    @requestedTargetSettings = readDraft(fields: fields)
                    loadSoftwareDatabase

                    if securityTools || !@registry.changes.empty?
                        @resolutionDraft = fields
                        return false
                    end
                end

                Storage::View.ask(text: TargetDefaults::ApplySettings, warning: true)

                unless getUserAgreement
                    return true
                end
            end

            if profile
                transferProfile(target: target)
            end

            if fields
                TargetRegistry.verify(target: target)
                applyDraft(target: target, fields: fields)
            end

            !components
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
