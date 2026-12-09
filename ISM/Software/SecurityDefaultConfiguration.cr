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

            getter fileUser : String
            getter fileGroup : String
            getter fileMode : String
            getter directoryUser : String
            getter directoryGroup : String
            getter directoryMode : String

            def initialize( @fileUser = Default::FileUser,
                            @fileGroup = Default::FileGroup,
                            @fileMode = Default::FileMode,
                            @directoryUser = Default::DirectoryUser,
                            @directoryGroup = Default::DirectoryGroup,
                            @directoryMode = Default::DirectoryMode)
            end

        end

    end

end
