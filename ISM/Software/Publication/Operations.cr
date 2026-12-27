module ISM

    class Software

        module Publication

            @@pending = Set(Array(String)).new

            def self.catalogue(software : Information)
                lines = software.resources[Default::Catalogues]? || return [] of Array(String)

                lines.map do |line|
                    parts = line.strip.split(" | ")

                    if line.matches?(Default::Control) || line.includes?("..") || parts.any?(&.empty?)
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end

                    if parts.first? == "Xml" && parts.last.matches?(Default::XmlFile)
                        if parts.size == 3 && parts[1] == "Create"
                            next ["xmlcatalog", "--noout", "--create", parts.last]
                        end

                        if parts.size == 6 && parts[1] == "Add" && Default::XmlKinds.includes?(parts[2]) &&
                           parts[3].matches?(/\A(?:-\/\/|https?:\/\/)[a-zA-Z0-9 ._:\/+%-]+\z/) &&
                           parts[4].matches?(/\A(?:(?:file:\/\/)?\/(?:usr\/share\/xml|etc\/xml)\/|https?:\/\/)[\w.+:\/-]+\z/)
                            next ["xmlcatalog", "--noout", "--add"] + parts[2..]
                        end
                    elsif parts.first? == "Sgml" && parts.size == 4 && {"Add", "Remove"}.includes?(parts[1]) &&
                          parts[2].matches?(Default::SgmlFile) && (parts[3].matches?(Default::SgmlFile) || parts[3].matches?(/\A\/usr\/share\/sgml\/[\w.+\/-]+\z/))
                        next ["install-catalog", "--" + parts[1].downcase, parts[2], parts[3]]
                    end

                    raise ArgumentError.new(Default::Invalid % software.fullName)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.modules(version : String)
                unless version.matches?(/\A[\w][\w.+-]*\z/) && !version.includes?("..")
                    raise ArgumentError.new("Invalid module release")
                end

                @@pending.add(["depmod", version])
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.collect(paths, removal = false)
                paths.each do |path|
                    case path
                    when /\A\/usr\/share\/applications\/.+\.desktop\z/
                        @@pending.add(Default::CacheTools[:desktop])
                    when /\A\/usr\/share\/glib-2\.0\/schemas\/.+\.(?:xml|override)\z/
                        @@pending.add(Default::CacheTools[:schemas])
                    when /\/gdk-pixbuf-2\.0\/[^\/]+\/loaders\/[^\/]+\.so\z/
                        @@pending.add(Default::CacheTools[:loaders])
                    when /\/gtk-3\.0\/[^\/]+\/immodules\/[^\/]+\.so\z/
                        @@pending.add(Default::CacheTools[:input])
                    when /\A\/(?:usr\/lib|etc)\/udev\/hwdb\.d\/.+\.hwdb\z/
                        @@pending.add(Default::CacheTools[:hardware])
                    when Default::Info
                        action = removal ? ["--delete"] : [] of String

                        @@pending.add(["install-info", "--dir-file=/usr/share/info/dir"] + action + [path])
                    else
                        if theme = Default::Theme.match(path)
                            @@pending.add(["gtk-update-icon-cache", "-qtf", "/usr/share/icons/" + theme[1]])
                        elsif release = Default::Modules.match(path)
                            modules(version: release[1])
                        end
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.execute(arguments : Array(String), optional = false)
                program = arguments.first

                unless Default::Maintenance.includes?(program) || Default::CacheTools.values.includes?(arguments)
                    raise ArgumentError.new("Unknown maintenance operation")
                end

                root = File.realpath(Ism.hostSettings.targetPath)
                entry = Default::Executables.map { |dir| File.join(dir, program) }.find do |candidate|
                    File.info?(File.join(root, candidate)).try { |info| info.file? && (info.permissions.value & 0o111) != 0 }
                end

                if optional && (!entry || (root != "/" && !Ism.targetSystemInformation.handleChroot))
                    return false
                end

                executable = entry || raise IO::Error.new("Missing maintenance tool #{program}")
                argv = arguments[1..]

                if root != "/"
                    unless Ism.targetSystemInformation.handleChroot
                        raise IO::Error.new("Target is unavailable for #{program}")
                    end

                    argv = [root, executable] + argv
                    executable = Default::Chroot.find! { |path| File.file?(path) }
                end

                status = Core::Security.runAsSuperUser do
                    ISM::Log.run(command: executable, args: argv, env: Default::Environment, clear_env: true,
                                input: :close, output: :inherit, error: :inherit, shell: false, chdir: "/")
                end

                unless status.success?
                    ISM::Error.show(className: "ISM::Software::Publication", functionName: program,
                                    errorTitle: ISM::Error::Default::ExecutionTitle,
                                    error: ISM::Error::Default::ExecutionReason, failedProcess: status)
                end

                true
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.flush
                @@pending.dup.each do |arguments|
                    if execute(arguments: arguments, optional: true)
                        @@pending.delete(arguments)
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end
        end

        protected def maintainTarget
        rescue failure
            ISM::Error.propagate(failure)
        end

        private def publishOperations(paths, previous)
            bootstrapTransition

            if @information.passEnabled
                return
            end

            requestServiceActivation(paths: paths, previous: previous)
            Publication.collect(paths: paths)
            Publication.collect(paths: previous - paths, removal: true)

            if paths.includes?("/usr/sbin/sshd") && paths.includes?("/usr/bin/ssh-keygen")
                Publication.execute(arguments: ["ssh-keygen", "-A"])
            end
            if paths.includes?("/usr/bin/dbus-uuidgen") && paths.includes?("/usr/bin/dbus-daemon")
                Publication.execute(arguments: ["dbus-uuidgen", "--ensure"])
            end
            if (paths.includes?("/usr/sbin/alsactl") || paths.includes?("/usr/bin/alsactl")) && targetPath == "/"
                Publication.execute(arguments: ["alsactl", "-L", "store"])
            end
            if Publication::Default::Accounts.all? { |tool| paths.includes?("/usr/sbin/" + tool) }
                Publication.execute(arguments: ["pwconv"])
                Publication.execute(arguments: ["grpconv"])
            end

            Publication.catalogue(software: @information).each do |args|
                section = args.first == "xmlcatalog" ? "/usr/share/xml/" : "/usr/share/sgml/"

                unless paths.any? { |path| path.starts_with?(section) }
                    raise ArgumentError.new(Default::Refused)
                end

                file = args.first == "xmlcatalog" ? args.last : args[2]
                destination = File.join(targetPath, file)

                if File.symlink?(destination) || File.symlink?(File.dirname(destination))
                    raise ArgumentError.new(Default::Refused)
                end
                if args.includes?("--create") && File.exists?(destination)
                    next
                end
                if args.includes?("--remove") && !File.file?(destination)
                    next
                end

                Publication.execute(arguments: args)
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
