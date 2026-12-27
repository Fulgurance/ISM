module ISM

    class Software

        class Accounts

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

            def verifyService
                policy = Core::Security::Default::Id.to_s
                users = records(database: Default::UserDatabase)
                groups = records(database: Default::GroupDatabase)
                service = users.select { |row| row[0] == @name || row[2] == policy || row[3] == policy }
                privateGroup = groups.select { |row| row[0] == @name || row[2] == policy }
                shadow = File.join(@root, "etc", Default::ShadowDatabase)

                unless service.size == 1 && service.first[0] == @name && service.first[2..3] == [policy, policy] &&
                       service.first.size == 7 && service.first[5] == Core::Security::Default::ServiceHome &&
                       Core::Security::Default::ServiceShells.includes?(service.first[6]) &&
                       privateGroup.size == 1 && privateGroup.first == [@name, privateGroup.first[1], policy, ""] &&
                       groups.none? { |row| row[3].split(',').includes?(@name) } && !File.symlink?(shadow) && File.file?(shadow)
                    raise IO::Error.new(Core::Security::Default::UnsafeService)
                end

                passwords = File.read_lines(filename: shadow).select { |row| row.starts_with?("#{@name}:") }
                password = service.first[1]

                if password == "x" && passwords.size == 1
                    password = passwords.first.split(':')[1]
                end

                unless Default::Locked.matches?(password)
                    raise IO::Error.new(Core::Security::Default::UnsafeService)
                end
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
end
