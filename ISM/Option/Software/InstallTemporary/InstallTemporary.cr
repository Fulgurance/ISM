module ISM

    module Option

        class Software

            class InstallTemporary < Install

                module Default

                    ShortText = "-it"
                    LongText = "installtemporary"
                    Description = "Install without adding favourites. Existing memberships are preserved. Unneeded software can be removed by clean."
                    Usage = "#{CommandLine::Default::Name} software installtemporary [softwarename] ..."
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software installtemporary Python",
                        "#{CommandLine::Default::Name} software installtemporary Python Firefox"
                    }

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    install(temporary: true)
                end

            end

        end

    end

end
