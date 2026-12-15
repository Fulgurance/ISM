module ISM

    module Option

        class System

            class Component

                class Activate < CommandLine::Option

                    module Default

                        ShortText = "-a"
                        LongText = "activate"
                        Description = "Activate an option for a system component."
                        Usage = "#{CommandLine::Default::Name} system component [componentname] activate [optionname]"
                        Examples = Array(String){"#{CommandLine::Default::Name} system component DisplayManager activate Sddm"}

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
                        Component.changeOption(componentName: ARGV[2], optionName: ARGV[4], enabled: true)
                    end

                end

            end

        end

    end

end
