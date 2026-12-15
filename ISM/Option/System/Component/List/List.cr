module ISM

    module Option

        class System

            class Component

                class List < CommandLine::Option

                    module Default

                        ShortText = "-l"
                        LongText = "list"
                        Description = "List available components, their status and active options."
                        Usage = "#{CommandLine::Default::Name} system component list"
                        Examples = Array(String){"#{CommandLine::Default::Name} system component list"}
                        NoMatchFound = "No match found with the database for "
                        NoMatchFoundAdvice = "Try synchronizing the port database."
                        Title = "Available system components:"
                        EnabledText = "Enabled"
                        DisabledText = "Disabled"

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples)
                    end

                    def start
                        if Ism.components.empty?
                            puts "#{Default::NoMatchFound}#{ARGV[2].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            puts "\n"
                            puts "#{Default::Title.colorize(ISM::Core::Colour::Default::Green)}"
                            puts

                            Ism.components.each_with_index do |component, index|
                                status = (Ism.softwareIsInstalled(component) ? Default::EnabledText.colorize(ISM::Core::Colour::Default::Green) : Default::DisabledText.colorize(ISM::Core::Colour::Default::Red))
                                entries = Array(String).new

                                component.options.each do |option|
                                    if option.active
                                        entries << option.name
                                    end
                                end

                                component.selectedDependencies.each do |dependency|
                                    information = Ism.getSoftwareInformation(dependency)
                                    entries << information.name
                                end

                                enabledOptions = entries.join(", ")

                                if enabledOptions.empty?
                                    enabledOptions = "none"
                                end

                                #For each component, show if it is enabled and there is anything set
                                entry = <<-ENTRY
                                #{component.name}: #{enabledOptions.colorize(ISM::Core::Colour::Default::Green)}
                                ENTRY

                                puts entry

                            end
                        end

                    end

                end

            end

        end

    end

end
