class ISM::Software::Configuration
    class Store
        module Messages
            NoCreation = "The provider does not allow creation of %s"
            Permissions = "Unable to preserve the configuration permissions"
            Private = "A secret requires a private file with no group or public permissions"
            Refused = "Configuration ownership was not accepted"
            Adopt = "Manage the existing unregistered file %s?"
            User = "User"
            Created = "Created configuration file %s"
        end

        alias Record = ISM::Software::Information::InstalledFile

        class Change
            getter choices = Hash(Entry, Bool).new
            getter file : ConfigFile
            getter original : String?
            property parser : Parser
            property remove = false
            property adopted = false
            property backup : String?
            property temporary : String?
            property published = false

            def initialize(@file, @original)
                @parser = Parser.open(@file, @original || "")
            end
        end

        getter changes = Hash(String, Change).new
        @records : Array(Record)
        @root : String
        @recordDigest : String
        @created = Array(String).new

        def initialize(@software : ISM::Software::Information)
            @root = ISM::Error.guard { File.realpath(Ism.settings.rootPath) }
            @records = @software.installedFiles.clone
            @recordDigest = ISM::Error.guard { Digest::SHA512.new.file(@software.installedFilePath).hexfinal }
        end

        private def checked(logical : String)
            ISM::Component::Managed::Default::Supported.each do |key, file|
                if file == logical && (Ism.registry.definitions.has_key?(key) || File.exists?(ISM::Component::Managed.state(@root, key)))
                    raise IO::Error.new(ISM::Core::Interface.conflict(logical, key, @software.fullVersionName))
                end
            end

            if logical == ISM::Core::Environment::Default::Profile
                raise IO::Error.new(Default::Unsafe)
            end

            path = Lifecycle.path(@root, logical)
            ISM::Software::SecurityMetadata::MountGuard.new(@root, false).checkDestination(path)
            path
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def read(logical)
            path = checked(logical)

            unless info = File.info?(path, follow_symlinks: false)
                return nil
            end
            unless info.file? && (info.permissions.value & 0o7000) == 0
                raise IO::Error.new(Default::Unsafe)
            end
            Lifecycle.safeRead(path)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def document(file : ConfigFile)
            @changes[file.path]? || Change.new(file, ISM::Core::Security.runAsSuperUser(propagate: true) { read(file.path) })
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def queue(change : Change, entry : Entry, value : String?, index : Int32)
            path = change.file.path

            owners = Ism.installedSoftwares.select do |other|
                other.fullVersionName != @software.fullVersionName && other.installedFiles.any? { |record| record.path == path }
            end

            unless owners.empty?
                raise ArgumentError.new(ISM::Core::Interface.conflict(path, owners.map(&.fullVersionName).join(", "), @software.fullVersionName))
            end

            if change.original.nil? && entry.kind == "flag" && value == "false" && !@changes.has_key?(path)
                return
            end
            prior = @records.find { |r| r.path == path }

            if change.original.nil? && (!change.file.creatable || (value.nil? && !@changes.has_key?(path)))
                raise ArgumentError.new(Messages::NoCreation % path)
            end
            if prior && prior.generatedConfiguration && change.original && prior.checksum != "sha512:#{Digest::SHA512.hexdigest(change.original.not_nil!)}"
                change.adopted = true
            end
            if change.original && !prior && !change.adopted
                ISM::Core::Notification.printQuestion(Messages::Adopt % path)
                unless Ism.getUserAgreement
                    raise ArgumentError.new(Messages::Refused)
                end
                change.adopted = true
            end
            generated = prior.try(&.generatedConfiguration) || (!prior && !change.original)
            reset = value.nil?
            change.choices[entry] = reset
            baseline = @software.configurationDefaults.find do |item|
                item.file == path && item.keyword == entry.keyword && item.section == entry.section
            end

            replacement = reset && !generated ? (baseline.try(&.value) || entry.defaultValue) : value
            latest = @software.configurationHistory.reverse_each.find do |edit|
                edit.file == path && edit.keyword == entry.keyword && edit.section == entry.section
            end

            if !@changes.has_key?(path) && change.parser.occurrences(entry: entry)[index]?.try(&.value) == replacement &&
               latest && latest.automatic == reset
                return
            end
            parser = change.parser.change(entry, replacement, index)
            change.remove = !!(reset && generated && !change.adopted && parser.emptyGenerated?)
            if change.remove && !change.original
                @changes.delete(path)
                return
            end
            change.parser = parser
            @changes[path] = change
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def verify(change)
            unless read(change.file.path) == change.original
                raise IO::Error.new(Default::Changed)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def prepare(change, map, metadata)
            verify(change)
            change.parser.validate
            logical = change.file.path
            path = checked(logical)
            previous = @records.find { |r| r.path == logical }
            @records.reject! { |r| r.path == logical }
            parent = @root

            logical.lchop('/').split('/')[0...-1].each do |part|
                parent = File.join(parent, part)

                if !Dir.exists?(parent)
                    if parent == File.join(@root, "etc")
                        raise IO::Error.new(Default::Unsafe)
                    end
                    name = parent.lchop(@root.rstrip('/'))
                    checked(name)
                    Dir.mkdir(parent, 0o700)
                    @created << parent
                    metadata.apply(parent, map.descriptor(name, parent))
                    directory = Record.new(name)
                    directory.generatedConfiguration = true
                    directory.installationPass = ISM::CommandLine::Default::FinalInstallationPass
                    unless @records.any? { |r| r.path == name }
                        @records << directory
                    end
                end
                info = File.info(parent, follow_symlinks: false)

                unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o022) == 0
                    raise IO::Error.new(Default::Unsafe)
                end
            end
            if change.remove
                return
            end
            tmp = File.tempfile(".ism-config-", nil, dir: parent)
            change.temporary = tmp.path
            begin
                tmp.print(change.parser.text)
                tmp.flush
                tmp.fsync
            ensure
                tmp.close
            end
            if change.original
                status = Ism.runSystemCommand(executable: "/usr/bin/cp", arguments: ["--attributes-only", "--preserve=all", "--", path, tmp.path],
                                              path: "/", input: IO::Memory.new, quiet: true)
                unless status.success?
                    raise IO::Error.new(Messages::Permissions)
                end
            else
                metadata.apply(tmp.path, map.descriptor(logical, tmp.path), label: false)
            end
            if change.file.entries.any?(&.secret?) && (File.info(tmp.path).permissions.value & 0o077) != 0
                raise IO::Error.new(Messages::Private)
            end
            unless Lifecycle.safeRead(tmp.path) == change.parser.text
                raise IO::Error.new(Default::Changed)
            end
            record = Record.capture(logical, tmp.path).not_nil!
            record.installationPass = ISM::CommandLine::Default::FinalInstallationPass
            record.adoptedConfiguration = change.adopted || !!previous.try(&.adoptedConfiguration)
            record.generatedConfiguration = !record.adoptedConfiguration && (previous.try(&.generatedConfiguration) || !previous)
            if old = previous
                record.installationPass = old.installationPass
                record.distributedChecksum = old.distributedChecksum || (
                    unless record.generatedConfiguration || record.adoptedConfiguration
                        old.checksum
                    end
                )
            end
            @records << record
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def publish(change, map, metadata)
            verify(change)
            path = checked(change.file.path)

            if change.original
                backup = File.join(File.dirname(path), ".ism-original-#{Random::Secure.hex(16)}")
                File.link(path, backup)
                change.backup = backup
                if change.remove
                    File.delete(path)
                else
                    File.rename(change.temporary.not_nil!, path)
                end
            elsif !change.remove
                File.link(change.temporary.not_nil!, path)
            end
            change.published = true
            if !change.original && !change.remove
                metadata.applyLabel(path, map.descriptor(change.file.path, path).selinux.label)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def finish(success)
            @changes.values.reverse_each do |change|
                if !success && change.published
                    path = checked(change.file.path)

                    if backup = change.backup
                        File.rename(backup, path)
                    elsif !change.remove
                        File.delete?(path)
                    end
                end
                change.backup.try { |backup| File.delete?(backup) }
                change.temporary.try { |temp| File.delete?(temp) }
            end
            unless success
                @created.reverse_each { |dir| 
                if Dir.empty?(dir)
                    Dir.delete(dir)
                end
             }
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def configurationEdits
            history = @software.configurationHistory.dup
            time = Time.utc.to_rfc3339
            transaction = Random::Secure.hex

            @changes.each_value do |change|
                previous = Parser.open(change.file, change.original || String.new)
                current = change.parser
                before = Digest::SHA512.hexdigest(previous.text)
                after = Digest::SHA512.hexdigest(current.text)

                change.file.entries.each do |entry|
                    old = previous.occurrences(entry).map(&.value)
                    fresh = current.occurrences(entry).map(&.value)

                    if old != fresh || change.choices.has_key?(entry)
                        edit = Information::ConfigurationEdit.new
                        edit.time = time
                        edit.transaction = transaction
                        edit.requester = Messages::User
                        edit.automatic = change.choices[entry]? || false
                        edit.section = entry.section
                        edit.file = change.file.path
                        edit.keyword = entry.keyword
                        edit.beforeDigest = before
                        edit.afterDigest = after
                        edit.previous = entry.secret? ? Default::Hidden : old.inspect
                        edit.current = entry.secret? ? Default::Hidden : fresh.inspect
                        history << edit
                    end
                end
            end

            return history
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def commit
            if @changes.empty?
                return
            end
            mapPath = File.join(File.dirname(@software.installedFilePath), Default::Map)
            map = ISM::Software::SecurityMap.fromData(Lifecycle.safeRead(mapPath), mapPath)
            metadata = ISM::Software::SecurityMetadata.new(Ism)
            success = false

            begin
                ISM::Core::Security.runAsSuperUser(propagate: true) do
                    @changes.each_value { |change| prepare(change, map, metadata) }
                    @changes.each_value { |change| publish(change, map, metadata) }
                end
                unless Digest::SHA512.new.file(@software.installedFilePath).hexfinal == @recordDigest
                    raise IO::Error.new(Default::Changed)
                end
                originalHistory = @software.configurationHistory
                @software.configurationHistory = configurationEdits

                begin
                    Ism.saveConfigurationRecords(software: @software, records: @records)
                rescue ismFailure
                    @software.configurationHistory = originalHistory
                    ISM::Error.propagate(ismFailure)
                end
                success = true
            ensure
                ISM::Core::Security.runAsSuperUser(propagate: true) { finish(success) }
            end
            @changes.each_value do |change|
                unless change.original || change.remove
                    ISM::Core::Notification.runningProcess(Messages::Created % change.file.path.colorize(ISM::Core::Colour::Default::Magenta))
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end

class ISM::CommandLine
    # The command holds the exclusive installed-record lock throughout the edit.
    def saveConfigurationRecords(software, records)
        replaceInstalledFileList(software, records)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
