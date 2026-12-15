module ISM

    module Option

        class System

            class Component

                class Desactivate < CommandLine::Option

                    module Default

                        ShortText = "-d"
                        LongText = "desactivate"
                        Description = "Deactivate an option for a system component."
                        Usage = "#{CommandLine::Default::Name} system component [componentname] desactivate [optionname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} system component DisplayManager desactivate Sddm"}

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 2,
                                subjectFirst: true)
                    end

                    def start
                        Component.changeOption(componentName: ARGV[2], optionName: ARGV[4], enabled: false)
                    end

                end

            end

        end

    end

end
