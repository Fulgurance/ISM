module ISM

    class Software

        class SecurityDescriptor

            module Default

                SourcesPathEntryName = "Sources"
                ToolsPathEntryName = "Tools"

            end

            def_clone

            include ISM::Core::Data::Exportable

            def self.fromData(document : Core::Data)
                document.validateSections("TARGET", "TYPE", "USER", "GROUP", "MODE", "CAPABILITIES", "ACL", "SELINUX")
                object = new
                object.loadData(document)
                return object
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            getter target : String?
            getter type : String?
            getter user : String
            getter group : String
            getter mode : String

            getter capabilities : String?
            getter acl : Software::SecurityAcl
            getter selinux : Software::SecuritySelinux

            def initialize( @target : String? = nil,
                            @user = String.new,
                            @group = String.new,
                            @mode = String.new,
                            @type : String? = nil,
                            @capabilities : String? = nil,
                            @acl = Software::SecurityAcl.new,
                            @selinux = Software::SecuritySelinux.new("policy"))
            end

        end

    end

end
