module ISM
    class AccountPlan
        def_clone
        getter group, supplementary, shell
        module Default
            UserFields = %w(Name Uid Group Comment HomeDirectory Shell CreateHome System SupplementaryGroups)
            GroupFields = %w(Name Gid System)
            Name = /\A[a-z_][a-z0-9_-]{0,31}\z/
            Directory = "var/lib/ism-accounts"
        end

        getter name : String
        getter id : Int32
        getter user : Bool

        private def number(value : String) : Int32
            if value == "securityId"
                return Core::Security::Default::Id
            end
            unless /\A(0|[1-9][0-9]{0,8})\z/.matches?(value)
                raise ArgumentError.new("Expected a decimal account ID")
            end
            value.to_i
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def flag(value : String?) : Bool?
            case value
            when "true" then true
            when "false" then false
            when nil then nil
            else raise ArgumentError.new("Expected true or false in account declaration")
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        @group : String | Int32 | Nil
        @home : String?
        @shell : String?
        @comment : String?
        @createHome : Bool?
        @supplementary = Array(String).new

        def initialize(@user : Bool, fields : Hash(String, String))
            @name = fields["Name"]
            @id = number(fields[@user ? "Uid" : "Gid"])
            @system = flag(fields["System"]?) || false

            ISM::Error.guard do
                unless Default::Name.matches?(@name) && (@id == 0) == (@name == "root") &&
                       (@id == Core::Security::Default::Id) == (@name == CommandLine::Default::Name)
                    raise ArgumentError.new("Account name or reserved ID conflict for #{@name}")
                end
                unless @user
                    return
                end
                primary = fields["Group"]
                numeric = primary == "securityId" || primary.to_i?
                @group = numeric ? number(primary) : primary

                unless @group.is_a?(Int32) || Default::Name.matches?(primary)
                    raise ArgumentError.new("Invalid primary group")
                end
                @comment = fields["Comment"]?
                @shell = fields["Shell"]?
                @home = fields["HomeDirectory"]?
                @createHome = flag(fields["CreateHome"]?)

                if groups = fields["SupplementaryGroups"]?
                    @supplementary = groups.split(',')

                    unless @supplementary.uniq == @supplementary && @supplementary.all? { |entry| Default::Name.matches?(entry) }
                        raise ArgumentError.new("Invalid supplementary groups")
                    end
                end
                @shell.try { |shell| Software::Information.validateProgram(shell) }
                if protectedAccount? && !@supplementary.empty?
                    raise ArgumentError.new("Reserved accounts cannot request extra groups")
                end
                if home = @home
                    unless home.starts_with?('/') && home != "/" && File.expand_path(home, "/") == home
                        raise ArgumentError.new("Invalid home directory")
                    end
                end
                if @createHome && !{"/var/lib/#{@name}", "/var/run/#{@name}", "/home/#{@name}"}.includes?(@home)
                    raise ArgumentError.new("Unexpected home creation for #{@name}")
                end
                if protectedAccount? && (@home != (@id.zero? ? "/root" : "/var/lib/#{@name}") || @shell.nil? || @group != @id)
                    raise ArgumentError.new("Invalid reserved account declaration")
                end
            end
        end

        protected def protectedAccount?
            @id.zero? || @id == Core::Security::Default::Id
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end

module ISM
    class Software
        class Information
            ShellRegistryPath = "etc/shells"
            ResourceSections = {Configuration::Lifecycle::Default::Files, LocalTools::Default::Section, "LOCALEGENERATOR", "STRIPPING", "GROUPS", "USERS", "SHELLS", "LOGINDENIALPROGRAMS", "COMPONENTS", "PROVIDES", "MULTIPLEVERSIONS", "COLLECTCOMPONENTS", "PORTCOMMIT"}
            getter resources = Hash(String, Array(String)).new
            getter accounts = Array(AccountPlan).new
            getter shells = Array(String).new
            getter loginDenialPrograms = Array(String).new

            def notifyRegistration(index, limit)
                if @accounts.empty?
                    Ism.updateInstallationTerminalTitle(index, limit, port, name, version, action: "Register software")
                    Core::Notification.accountAction(index, limit, "Register software", fullVersionName)
                else
                    @accounts.each do |account|
                        action = account.user ? "Create system user" : "Create system group"
                        Ism.updateInstallationTerminalTitle(index, limit, port, name, version, action: action)
                        Core::Notification.accountAction(index, limit, action, account.name)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def declarativeRecipe?
                @shells.empty? && @loginDenialPrograms.empty? &&
                    (!@accounts.empty? || !@dependencies.empty? || @options.any? { |o| !o.declaredDependencies.empty? })
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def declarative?
                info = File.info?(requireFilePath, follow_symlinks: false)

                if info && info.file?
                    return false
                end
                if info || !declarativeRecipe?
                    raise ArgumentError.new("Missing or unsafe installer for #{fullVersionName}")
                end
                true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.validateProgram(path : String)
                unless path.matches?(/\A\/[a-zA-Z0-9_.+\/-]+\z/) && File.expand_path(path, "/") == path
                    raise ArgumentError.new("Invalid program path #{path.inspect}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def resources=(sections : Hash(String, Array(String)))
                LocalTools.parse(lines: sections[LocalTools::Default::Section]?)
                accounts = Array(AccountPlan).new

                sections.each do |section, lines|
                    if lines.empty?
                        raise ArgumentError.new("Empty #{section}")
                    end
                    unless section == "GROUPS" || section == "USERS"
                        next
                    end
                    user = section == "USERS"
                    allowed = user ? AccountPlan::Default::UserFields : AccountPlan::Default::GroupFields
                    entries = Array(Hash(String, String)).new
                    list = false

                    lines.each do |line|
                        if list && line.starts_with?("        ")
                            item = line[8..]

                            unless AccountPlan::Default::Name.matches?(item)
                                raise ArgumentError.new("Invalid group")
                            end
                            entries.last["SupplementaryGroups"] += ",#{item}"
                            next
                        end
                        match = /\A    ([a-z][A-Za-z]*):(?: ([^:\x00-\x1f\x7f]+))?\z/.match(line)

                        unless match
                            raise ArgumentError.new("Invalid #{section} field")
                        end
                        key = "#{match[1][0].upcase}#{match[1][1..]}"

                        if key == "Name"
                            entries << Hash(String, String).new
                        end
                        list = key == "SupplementaryGroups"

                        if entries.empty? || !allowed.includes?(key) || entries.last.has_key?(key) || list == !!match[2]?
                            raise ArgumentError.new("Unexpected #{section} field #{key}")
                        end
                        entries.last[key] = match[2]? || ""
                    end
                    entries.each do |fields|
                        if groups = fields["SupplementaryGroups"]?
                            if groups.empty?
                                raise ArgumentError.new("Empty supplementary groups")
                            end
                            fields["SupplementaryGroups"] = groups.lchop(',')
                        end
                        account = AccountPlan.new(user, fields)

                        if accounts.any? { |other| other.user == user && (other.name == account.name || other.id == account.id) }
                            raise ArgumentError.new("Duplicate identity in #{section}")
                        end
                        accounts << account
                    end
                end
                @accounts = accounts.sort_by { |account| account.user ? 1 : 0 }
                @shells = programs(sections["SHELLS"]?)
                @loginDenialPrograms = programs(sections["LOGINDENIALPROGRAMS"]?)

                unless (@shells & @loginDenialPrograms).empty?
                    raise ArgumentError.new("Conflicting shell declarations")
                end
                @resources = sections
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def programs(lines : Array(String)?)
                paths = Array(String).new

                lines.try &.each do |line|
                    path = line.strip
                    Information.validateProgram(path)
                    if line != "    #{path}" || paths.includes?(path)
                        raise ArgumentError.new("Invalid shell declaration")
                    end
                    paths << path
                end
                paths
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
