module ISM

    class AccountPlan

        def_clone
        getter group, supplementary, shell

        getter name : String
        getter id : Int32
        getter user : Bool

        private def number(value : String) : Int32
            if value == "adminGroupId"
                return Core::Security::Default::AdminId
            end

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
                securityGroup = @name == Core::Security::Default::AdminGroup

                if (@id == Core::Security::Default::AdminId) != securityGroup || (securityGroup && @user)
                    raise ArgumentError.new("Reserved administrator group conflict")
                end

                if !@system && (@id == Core::Security::Default::Id || securityGroup)
                    raise ArgumentError.new("ISM accounts require system registration")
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
                if @group == Core::Security::Default::AdminGroup || @group == Core::Security::Default::AdminId ||
                   @supplementary.includes?(Core::Security::Default::AdminGroup) ||
                   (@id == Core::Security::Default::Id && (@shell != Core::Security::Default::ServiceShell || !@createHome))
                    raise ArgumentError.new(Core::Security::Default::UnsafeService)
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
            @id.zero? || @id == Core::Security::Default::Id || @id == Core::Security::Default::AdminId
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
