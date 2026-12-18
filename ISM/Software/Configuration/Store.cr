class ISM::Software::Configuration
    class Store
        module Messages
            Shared = "Another installed package owns %s"
            NoCreation = "The provider does not allow creation of %s"
            Permissions = "Unable to preserve the configuration permissions"
            Private = "A secret requires a private file with no group or public permissions"
            Refused = "Configuration ownership was not accepted"
            Adopt = "Manage the existing unregistered file %s?"
            Created = "Created configuration file %s"
        end

        alias Record = ISM::Software::Information::InstalledFile

        class Change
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
            @root = File.realpath(Ism.settings.rootPath)
            @records = @software.installedFiles.clone
            @recordDigest = Digest::SHA512.new.file(@software.installedFilePath).hexfinal
        end

        private def checked(logical : String)
            path = Lifecycle.path(@root, logical)
            ISM::Software::SecurityMetadata::MountGuard.new(@root, false).checkDestination(path)
            path
        end

        private def read(logical)
            path = checked(logical)
            return nil unless info = File.info?(path, follow_symlinks: false)
            raise IO::Error.new(Default::Unsafe) unless info.file? && (info.permissions.value & 0o7000) == 0
            Lifecycle.safeRead(path)
        end

        def document(file : ConfigFile)
            @changes[file.path]? || Change.new(file, ISM::Core::Security.runAsSuperUser(propagate: true) { read(file.path) })
        end

        def queue(change : Change, entry : Entry, value : String?, index : Int32)
            path = change.file.path
            if Ism.installedSoftwares.any? { |other| other.fullVersionName != @software.fullVersionName && other.installedFiles.any? { |record| record.path == path } }
                raise ArgumentError.new(Messages::Shared % path)
            end
            return if change.original.nil? && entry.kind == "flag" && value == "false" && !@changes.has_key?(path)
            prior = @records.find { |r| r.path == path }
            if change.original.nil? && (!change.file.creatable || (value.nil? && !@changes.has_key?(path)))
                raise ArgumentError.new(Messages::NoCreation % path)
            end
            if prior && prior.generatedConfiguration && change.original && prior.checksum != "sha512:#{Digest::SHA512.hexdigest(change.original.not_nil!)}"
                change.adopted = true
            end
            if change.original && !prior && !change.adopted
                ISM::Core::Notification.printQuestion(Messages::Adopt % path)
                raise ArgumentError.new(Messages::Refused) unless Ism.getUserAgreement
                change.adopted = true
            end
            generated = prior.try(&.generatedConfiguration) || (!prior && !change.original)
            reset = value.nil?
            replacement = reset && !generated ? entry.defaultValue : value
            parser = change.parser.change(entry, replacement, index)
            change.remove = !!(reset && generated && !change.adopted && parser.emptyGenerated?)
            if change.remove && !change.original
                @changes.delete(path)
                return
            end
            change.parser = parser
            @changes[path] = change
        end

        private def verify(change)
            raise IO::Error.new(Default::Changed) unless read(change.file.path) == change.original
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
                    raise IO::Error.new(Default::Unsafe) if parent == File.join(@root, "etc")
                    name = parent.lchop(@root.rstrip('/'))
                    checked(name)
                    Dir.mkdir(parent, 0o700)
                    @created << parent
                    metadata.apply(parent, map.descriptor(name, parent))
                    directory = Record.new(name)
                    directory.generatedConfiguration = true
                    directory.installationPass = ISM::CommandLine::Default::FinalInstallationPass
                    @records << directory unless @records.any? { |r| r.path == name }
                end
                info = File.info(parent, follow_symlinks: false)
                raise IO::Error.new(Default::Unsafe) unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o022) == 0
            end
            return if change.remove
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
                raise IO::Error.new(Messages::Permissions) unless status.success?
            else
                metadata.apply(tmp.path, map.descriptor(logical, tmp.path), label: false)
            end
            if change.file.entries.any?(&.secret?) && (File.info(tmp.path).permissions.value & 0o077) != 0
                raise IO::Error.new(Messages::Private)
            end
            raise IO::Error.new(Default::Changed) unless Lifecycle.safeRead(tmp.path) == change.parser.text
            record = Record.capture(logical, tmp.path).not_nil!
            record.installationPass = ISM::CommandLine::Default::FinalInstallationPass
            record.adoptedConfiguration = change.adopted || !!previous.try(&.adoptedConfiguration)
            record.generatedConfiguration = !record.adoptedConfiguration && (previous.try(&.generatedConfiguration) || !previous)
            if old = previous
                record.installationPass = old.installationPass
                record.distributedChecksum = old.distributedChecksum || (old.checksum unless record.generatedConfiguration || record.adoptedConfiguration)
            end
            @records << record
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
            @created.reverse_each { |dir| Dir.delete(dir) if Dir.empty?(dir) } unless success
        end

        def commit
            return if @changes.empty?
            mapPath = File.join(File.dirname(@software.installedFilePath), Default::Map)
            map = ISM::Software::SecurityMap.fromData(Lifecycle.safeRead(mapPath), mapPath)
            metadata = ISM::Software::SecurityMetadata.new(Ism)
            success = false
            begin
                ISM::Core::Security.runAsSuperUser(propagate: true) do
                    @changes.each_value { |change| prepare(change, map, metadata) }
                    @changes.each_value { |change| publish(change, map, metadata) }
                end
                raise IO::Error.new(Default::Changed) unless Digest::SHA512.new.file(@software.installedFilePath).hexfinal == @recordDigest
                Ism.saveConfigurationRecords(@software, @records)
                success = true
            ensure
                ISM::Core::Security.runAsSuperUser(propagate: true) { finish(success) }
            end
            @changes.each_value do |change|
                ISM::Core::Notification.runningProcess(Messages::Created % change.file.path.colorize(ISM::Core::Colour::Default::Magenta)) unless change.original || change.remove
            end
        end
    end
end

class ISM::CommandLine
    # The command holds the exclusive installed-record lock throughout the edit.
    def saveConfigurationRecords(software, records)
        replaceInstalledFileList(software, records)
    end
end
