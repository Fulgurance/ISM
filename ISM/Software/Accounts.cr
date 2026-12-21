module ISM

    class Software

        class Accounts

            module Default

                UserDatabase = "passwd"
                GroupDatabase = "group"
                UserAdd = "useradd"
                UserDel = "userdel"
                GroupAdd = "groupadd"
                GroupDel = "groupdel"
                InvalidAccount = "Invalid account name or identifier for %s."
                InvalidDatabase = "Cannot verify the target account database at %s."
                Conflict = "The requested identity conflicts with the target account database for %s."
                Failure = "Could not complete %s for %s."
                InvalidOptions = "Conflicting account options for %s."
                InvalidName = /[:\x00-\x1f\x7f,\/]/
                InvalidField = /[:\x00\r\n]/
                InvalidArgument = /[\x00\r\n]/
                InvalidId = UInt32::MAX
                ToolDirectories = {"/usr/sbin", "/usr/bin"}

            end

            class Conflict < ArgumentError
            end

            def initialize(@name : String, @user : Bool, @root : String)
                ISM::Error.guard do
                    validateName(value: @name)
                    @root = File.realpath(@root)
                end
            end

            # A lookup always uses the destination, including during construction of a new root.
            # Example: the host can have a different dialout gid.
            private def records(database : String) : Array(Array(String))
                directory = File.join(@root, "etc")
                path = File.join(directory, database)

                if File.symlink?(directory) || File.symlink?(path)
                    raise IO::Error.new(Default::InvalidDatabase % path)
                end

                rows = Array(Array(String)).new

                File.each_line(path) do |line|
                    if line.empty? || line.starts_with?('#') || line.starts_with?('+') || line.starts_with?('-')
                        next
                    end

                    fields = line.split(':')

                    if fields.size < 4 || !fields[2].to_u32? || (database == Default::UserDatabase && !fields[3].to_u32?)
                        raise IO::Error.new(Default::InvalidDatabase % path)
                    end

                    rows << fields
                end

                return rows
            rescue exception : File::NotFoundError
                return Array(Array(String)).new
            end

            private def validateName(value : String)
                if value.empty? || value.starts_with?('-') || value.starts_with?('+') || Default::InvalidName.matches?(value)
                    raise ArgumentError.new(Default::InvalidAccount % value.inspect)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def identifier(value : Int) : UInt32
                if value.negative? || value >= Default::InvalidId
                    raise ArgumentError.new(Default::InvalidAccount % @name)
                end

                return value.to_u32
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Resolve a primary group by name or gid before checking an existing user.
            private def primaryGroup(group : String | Int) : UInt32
                groups = records(database: Default::GroupDatabase)

                if group.is_a?(Int)
                    gid = identifier(value: group)
                    match = groups.find { |row| row[2].to_u32 == gid }
                else
                    validateName(value: group)
                    match = groups.find { |row| row[0] == group }
                end

                if !match
                    raise Conflict.new(Default::Conflict % group)
                end

                return match[2].to_u32
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # An explicit uid or gid must match, including zero. Only nonUnique permits sharing an id.
            private def exists?(id : UInt32?, gid : UInt32?, nonUnique : Bool) : Bool
                rows = records(database: @user ? Default::UserDatabase : Default::GroupDatabase)
                matches = rows.select { |row| row[0] == @name }
                existing = matches.first?

                if matches.size > 1 || (id && !nonUnique && rows.any? { |row| row[0] != @name && row[2].to_u32 == id })
                    raise Conflict.new(Default::Conflict % @name)
                end

                if !existing
                    return false
                end

                if (id && existing[2].to_u32 != id) || (gid && existing[3].to_u32 != gid)
                    raise Conflict.new(Default::Conflict % @name)
                end

                return true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Run the host shadow utility with the configured root and literal arguments.
            private def execute(program : String, arguments : Array(String)) : Process::Status
                directory = Default::ToolDirectories.find { |path| File.file?(File.join(path, program)) }

                if !directory
                    raise IO::Error.new(Default::Failure % {program, @name})
                end

                commandArguments = Array(String).new

                if @root != "/"
                    commandArguments << "-R" << @root
                end

                commandArguments.concat(arguments)
                commandArguments << "--" << @name
                return Ism.runSystemCommand(executable: File.join(directory, program), arguments: commandArguments,
                                            error: STDERR, installerOutput: true)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def failed(program : String, operation : String, status : Process::Status)
                ISM::Error.show(className: "ISM::Software",
                                functionName: operation,
                                errorTitle: Core::Security::Default::ExecutionFailureTitle,
                                error: Default::Failure % {program, @name},
                                failedProcess: status,
                                errorCode: Core::ExitCode::AccountOperationFailure)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Recheck the actual entry after creation, including a concurrent name collision.
            def create(arguments : Array(String), id : Int?, group : String | Int | Nil, nonUnique : Bool, privateGroup : Bool = false)
                if nonUnique && !id
                    raise ArgumentError.new(Default::InvalidOptions % @name)
                end

                requestedId = id.try { |value| identifier(value: value) }
                gid = group.try { |value| primaryGroup(group: value) }

                if exists?(id: requestedId, gid: gid, nonUnique: nonUnique)
                    if privateGroup
                        exists?(id: requestedId, gid: primaryGroup(group: @name), nonUnique: nonUnique)
                    end

                    return false
                end

                program = @user ? Default::UserAdd : Default::GroupAdd
                collision = @user ? Core::ExitCode::UserAdd::NameAlreadyInUse : Core::ExitCode::GroupAdd::GroupAlreadyExists
                status = execute(program: program, arguments: arguments)

                if !status.success? && status.exit_code? != collision
                    failed(program: program, operation: @user ? "addUser" : "addGroup", status: status)
                end

                if privateGroup
                    gid = primaryGroup(group: @name)
                end

                if !exists?(id: requestedId, gid: gid, nonUnique: nonUnique)
                    raise Conflict.new(Default::Conflict % "#{@name} (#{program} #{status})")
                end
                status.success?
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fingerprint : String?
                entries = records(@user ? Default::UserDatabase : Default::GroupDatabase).select { |row| row[0] == @name }

                if entries.empty?
                    return nil
                end
                if entries.size != 1
                    raise Conflict.new(Default::Conflict % @name)
                end
                record = entries.first
                # Membership changes must not transfer account ownership.
                Digest::SHA256.hexdigest((@user ? record : record.first(3)).join(':'))
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def validateGroup(name : String, id : Int32)
                unless primaryGroup(name) == id
                    raise Conflict.new(Default::Conflict % name)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def inUse?(id : Int32) : Bool
                if @user
                    # shadow can remove a same-named group as a side effect of userdel.
                    unless records(Default::GroupDatabase).any? { |row| row[0] == @name }
                        return false
                    end
                    config = File.join(@root, "etc/login.defs")

                    if File.symlink?(config) || !File.file?(config)
                        return true
                    end
                    return !File.read_lines(config).any? { |line| line.matches?(/^\s*USERGROUPS_ENAB\s+no(?:\s|$)/i) }
                end
                records(Default::UserDatabase).any? { |row| row[3].to_i64 == id } ||
                    records(Default::GroupDatabase).any? { |row| row[0] == @name && !row[3].empty? }
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # A repeated deletion is successful only when the requested entry is absent.
            def delete(arguments : Array(String))
                if !exists?(id: nil, gid: nil, nonUnique: false)
                    return
                end

                program = @user ? Default::UserDel : Default::GroupDel
                missing = @user ? Core::ExitCode::UserDel::UserDoesNotExist : Core::ExitCode::GroupDel::GroupDoesNotExist
                status = execute(program: program, arguments: arguments)

                if (!status.success? && status.exit_code? != missing) || exists?(id: nil, gid: nil, nonUnique: false)
                    failed(program: program, operation: @user ? "deleteUser" : "deleteGroup", status: status)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

    class AccountPlan
        alias Accounts = Software::Accounts

        # Append an optional value as a separate argument. Empty strings are explicit values.
        private def accountValue(arguments : Array(String), flag : String, value)
            if !value.nil?
                invalid = flag == "--selinux-range" ? Accounts::Default::InvalidArgument : Accounts::Default::InvalidField

                if invalid.matches?(value.to_s)
                    raise ArgumentError.new(Accounts::Default::InvalidOptions % flag)
                end

                arguments << flag << value.to_s
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def accountFlag(arguments : Array(String), flag : String, enabled : Bool)
            if enabled
                arguments << flag
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def accountNames(arguments : Array(String), flag : String, names : Array(String))
            if names.empty?
                return
            end

            names.each do |name|
                if name.empty? || Accounts::Default::InvalidName.matches?(name)
                    raise ArgumentError.new(Accounts::Default::InvalidAccount % name.inspect)
                end
            end

            arguments << flag << names.join(',')
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def accountDefaults(arguments : Array(String), overrides : Hash(String, String))
            overrides.each do |key, value|
                accountValue(arguments, "-K", "#{key}=#{value}")
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def accountError(operation : String, exception : Exception) : NoReturn
            code = exception.is_a?(Accounts::Conflict) ? Core::ExitCode::AccountConflict : Core::ExitCode::AccountOperationFailure
            ISM::Error.show(className: "ISM::Software",
                            functionName: operation,
                            errorTitle: Core::Security::Default::ExecutionFailureTitle,
                            error: exception.message.to_s,
                            exception: exception,
                            errorCode: code)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Create a user or accept the same identity on reinstallation.
        # Example: addUser(name: "ntp", uid: 123, group: "ntp", createHome: false)
        private def addUser(name : String, *, uid : Int? = nil, group : String | Int | Nil = nil,
                    supplementaryGroups = Array(String).new, comment : String? = nil,
                    homeDirectory : String? = nil, shell : String? = nil, createHome : Bool? = nil,
                    system = false, userGroup : Bool? = nil, nonUnique = false, baseDirectory : String? = nil,
                    skeletonDirectory : String? = nil, expireDate : String? = nil, inactiveDays : Int? = nil,
                    encryptedPassword : String? = nil, selinuxUser : String? = nil, selinuxRange : String? = nil,
                    noLogInit = false, allowBadName = false, addSubIds = false, overrides = Hash(String, String).new)
            if (group && userGroup) || (skeletonDirectory && !createHome) || (selinuxRange && !selinuxUser)
                raise ArgumentError.new(Accounts::Default::InvalidOptions % name)
            end

            arguments = Array(String).new
            accountValue(arguments, "-u", uid)
            accountValue(arguments, "-g", group)
            accountNames(arguments, "-G", supplementaryGroups)
            accountValue(arguments, "-c", comment)
            accountValue(arguments, "-d", homeDirectory)
            accountValue(arguments, "-s", shell)
            accountFlag(arguments, "-m", createHome == true)
            accountFlag(arguments, "-M", createHome == false)
            accountFlag(arguments, "-r", system)
            accountFlag(arguments, "-U", userGroup == true)
            accountFlag(arguments, "-N", userGroup == false)
            accountFlag(arguments, "-o", nonUnique)
            accountValue(arguments, "-b", baseDirectory)
            accountValue(arguments, "-k", skeletonDirectory)
            accountValue(arguments, "-e", expireDate)
            accountValue(arguments, "-f", inactiveDays)
            accountValue(arguments, "-p", encryptedPassword)
            accountValue(arguments, "-Z", selinuxUser)
            accountValue(arguments, "--selinux-range", selinuxRange)
            accountFlag(arguments, "-l", noLogInit)
            accountFlag(arguments, "--badname", allowBadName)
            accountFlag(arguments, "-F", addSubIds)
            accountDefaults(arguments, overrides)

            Accounts.new(name: name, user: true, root: Ism.settings.rootPath).create(arguments: arguments, id: uid, group: group, nonUnique: nonUnique, privateGroup: userGroup == true)
        rescue exception
            accountError(operation: "addUser", exception: exception)
        end

        # A fixed gid is never replaced by an automatically selected gid.
        # Example: addGroup(name: "dialout", gid: 10)
        private def addGroup(name : String, *, gid : Int? = nil, system = false, nonUnique = false,
                     encryptedPassword : String? = nil, users = Array(String).new, overrides = Hash(String, String).new)
            arguments = Array(String).new
            accountValue(arguments, "-g", gid)
            accountFlag(arguments, "-r", system)
            accountFlag(arguments, "-o", nonUnique)
            accountValue(arguments, "-p", encryptedPassword)
            accountNames(arguments, "-U", users)
            accountDefaults(arguments, overrides)

            Accounts.new(name: name, user: false, root: Ism.settings.rootPath).create(arguments: arguments, id: gid, group: nil, nonUnique: nonUnique)
        rescue exception
            accountError(operation: "addGroup", exception: exception)
        end

    end
end
