module ISM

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

            Accounts.new(name: name, user: true, root: Ism.hostSettings.targetPath).create(arguments: arguments, id: uid, group: group, nonUnique: nonUnique, privateGroup: userGroup == true)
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

            Accounts.new(name: name, user: false, root: Ism.hostSettings.targetPath).create(arguments: arguments, id: gid, group: nil, nonUnique: nonUnique)
        rescue exception
            accountError(operation: "addGroup", exception: exception)
        end

    end
end
