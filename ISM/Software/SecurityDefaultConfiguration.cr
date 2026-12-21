module ISM

    class Software

        class SecurityDefaultConfiguration

            module Default

                FileUser = "root"
                FileGroup = "root"
                FileMode = "0644"
                DirectoryUser = "root"
                DirectoryGroup = "root"
                DirectoryMode = "0755"

            end

            def_clone

            include ISM::Core::Data::Exportable

            def self.fromData(document : Core::Data)
                document.validateSections("FILE_USER", "FILE_GROUP", "FILE_MODE", "DIRECTORY_USER", "DIRECTORY_GROUP", "DIRECTORY_MODE", "CAPABILITIES", "ACL", "SELINUX")
                object = new
                object.loadData(document)
                return object
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            getter fileUser : String
            getter fileGroup : String
            getter fileMode : String
            getter directoryUser : String
            getter directoryGroup : String
            getter directoryMode : String

            getter capabilities : String?
            getter acl : Software::SecurityAcl
            getter selinux : Software::SecuritySelinux

            def initialize( @fileUser = Default::FileUser,
                            @fileGroup = Default::FileGroup,
                            @fileMode = Default::FileMode,
                            @directoryUser = Default::DirectoryUser,
                            @directoryGroup = Default::DirectoryGroup,
                            @directoryMode = Default::DirectoryMode,
                            @capabilities : String? = nil,
                            @acl = Software::SecurityAcl.new,
                            @selinux = Software::SecuritySelinux.new("policy"))
            end

        end

    end

end
