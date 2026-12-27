module ISM

    class AccountPlan

        # Only the manager records ownership. Nothing in the worker's package record
        # can turn an existing account into one that is eligible for deletion.
        protected def self.receipt(software : Software::Information, root : String, key : String, create : Bool) : String?
            directory = root
            guard = Software::SecurityMetadata::MountGuard.new(root)

            Default::Directory.split('/').each do |component|
                directory = File.join(directory, component)
                guard.checkDestination(directory)
                unless File.info?(directory, follow_symlinks: false)
                    unless create
                        return nil
                    end
                    Dir.mkdir(directory, directory == File.join(root, Default::Directory) ? 0o700 : 0o755)
                end

                info = File.info(directory, follow_symlinks: false)

                unless info.directory? && info.owner_id == "0" && (info.permissions.value & 0o022).zero?
                    raise IO::Error.new("Unsafe account record directory #{directory}")
                end
            end

            path = File.join(directory, Digest::SHA256.hexdigest("#{software.fullName}/#{key}"))
            guard.checkDestination(path)
            if info = File.info?(path, follow_symlinks: false)
                unless info.file? && info.owner_id == "0" && (info.permissions.value & 0o077).zero?
                    raise IO::Error.new("Unsafe account ownership record")
                end
            end
            path
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def key
            "#{@user ? "user" : "group"}/#{@name}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def validateGroups(account, software)
            providers = software.dependencies(includeInstalled: true).flat_map do |dependency|
                candidates = Ism.installedSoftwares.select { |item| item.fullName == dependency.fullName && !item.passEnabled }

                available = AvailableSoftware.new(dependency.port, dependency.name, candidates)
                Software::DependencyGraph.matches(available, dependency.versionDescriptor)
            end

            groups = (providers + [software]).flat_map(&.accounts).reject(&.user).uniq { |item| {item.name, item.id} }

            primary = groups.select { |item| item.name == @group || item.id == @group }

            unless primary.size == 1 && (!primary.first.protectedAccount? || primary.first.id == @id)
                raise ArgumentError.new("Missing or unauthorized primary group for #{@name}")
            end
            account.validateGroup(primary.first.name, primary.first.id)
            @supplementary.each do |name|
                matches = groups.select { |item| item.name == name }

                unless matches.size == 1 && !matches.first.protectedAccount? && !protectedAccount?
                    raise ArgumentError.new("Missing or unauthorized supplementary group #{name}")
                end
                account.validateGroup(name, matches.first.id)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def install(software : Software::Information)
            root = File.realpath(Ism.hostSettings.targetPath)
            account = Accounts.new(@name, @user, root)

            if protectedAccount? && root == "/" && !account.fingerprint
                raise IO::Error.new("Reserved accounts may only be created in a new target")
            end
            Core::Security.runAsSuperUser(propagate: true) do
                path = AccountPlan.receipt(software, root, key, true).not_nil!

                if @user
                    validateGroups(account, software)
                end

                previous = account.fingerprint

                if File.file?(path) && File.read_lines(path).last? != previous
                    File.delete(path)
                end

                created = if @user
                    addUser(name: @name, uid: @id, group: @group, comment: @comment, homeDirectory: @home,
                            encryptedPassword: @id == Core::Security::Default::Id ? Core::Security::Default::LockedPassword : nil,
                            shell: @shell, supplementaryGroups: @supplementary, createHome: @createHome, system: @system)
                else
                    addGroup(name: @name, gid: @id, system: @system)
                end

                if @user && @id == Core::Security::Default::Id
                    account.verifyService
                end

                if created && !protectedAccount?
                    file = File.tempfile("account", nil, dir: File.dirname(path))

                    begin
                        file.puts(software.fullName, @user ? "user" : "group", @name, @id, account.fingerprint.not_nil!)
                        file.close
                        File.rename(file.path, path)
                    ensure
                        file.close
                        File.delete?(file.path)
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Removal uses the original receipt even if the port has since changed.
        def remove(software : Software::Information)
            root = File.realpath(Ism.hostSettings.targetPath)

            Core::Security.runAsSuperUser(propagate: true) do
                path = AccountPlan.receipt(software, root, key, false)

                unless path && File.file?(path)
                    next
                end

                fields = File.read_lines(path)
                user = @user

                unless fields.size == 5 && fields[0] == software.fullName && fields[1] == (user ? "user" : "group") &&
                       fields[2] == @name && fields[3] == @id.to_s && Default::Name.matches?(fields[2])
                    raise IO::Error.new("Invalid account ownership record")
                end

                name = fields[2]
                id = fields[3].to_i
                account = Accounts.new(name, user, root)

                if id > 0 && id != Core::Security::Default::Id && !{"root", CommandLine::Default::Name}.includes?(name) &&
                   account.fingerprint == fields[4] && !account.inUse?(id)
                    Core::Notification.runningProcess("Remove system #{user ? "user" : "group"} #{name.colorize(Core::Colour::Default::Green)}")
                    account.delete(Array(String).new)
                elsif account.fingerprint
                    Core::Notification.runningProcess("Keep system #{user ? "user" : "group"} #{name.colorize(Core::Colour::Default::Green)} (changed or shared)")
                end
                File.delete(path)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
