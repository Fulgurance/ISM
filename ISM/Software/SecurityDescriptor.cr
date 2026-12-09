module ISM

    class Software

        class SecurityDescriptor

            module Default

                SourcesPathEntryName = "Sources"
                ToolsPathEntryName = "Tools"

            end

            def_clone

            include ISM::Core::Data::Exportable

            getter target : String
            getter user : String
            getter group : String
            getter mode : String

            def initialize( @target = String.new,
                            @user = String.new,
                            @group = String.new,
                            @mode = String.new)
            end

        end

    end

end
