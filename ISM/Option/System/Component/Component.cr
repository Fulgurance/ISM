module ISM

    module Option

        class System

            class Component < CommandLine::Option

                module Default

                    ShortText = "-c"
                    LongText = "component"
                    Description = "Manage and configure system components."
                    Usage = "#{CommandLine::Default::Name} system component [command]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} system component list",
                        "#{CommandLine::Default::Name} system component DisplayManager activate Sddm"
                    }
                    UnknownComponent = "No component named %s was found. Run #{CommandLine::Default::Name} system component list."
                    UnknownOption = "No option named %s was found for %s."
                    Enabled = "Enabling the option %s for the component %s"
                    Disabled = "Disabling the option %s for the component %s"
                    Options = [ Option::System::Component::List.new,
                                Option::System::Component::Setup.new,
                                Option::System::Component::SetupAll.new,
                                Option::System::Component::Activate.new,
                                Option::System::Component::Desactivate.new]

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                # Only change a component option after both names have been resolved.
                # Example: DisplayManager activate Sddm updates the DisplayManager settings.
                def self.changeOption(componentName : String, optionName : String, enabled : Bool)
                    component = Ism.getSoftwareInformation(userEntry: componentName, allowSearchByNameOnly: true, searchComponentsOnly: true)

                    if !component.isValid
                        Core::Notification.error(message: Default::UnknownComponent % componentName.inspect, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::UnknownComponent)
                        return
                    end

                    selection = component.options.find do |entry|
                        entry.name.downcase == optionName.downcase
                    end

                    if !selection
                        Core::Notification.error(message: Default::UnknownOption % {optionName.inspect, component.name}, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::UnknownOption)
                        return
                    end

                    if enabled
                        component.enableOption(selection.name)
                    else
                        component.disableOption(selection.name)
                    end

                    component.writeConfiguration(component.settingsFilePath)
                    message = enabled ? Default::Enabled : Default::Disabled
                    port = ISM::Port.colouredDisplayName(name: component.port, remoteColour: Core::Colour::Default::Red)
                    software = "#{port}:#{component.name.colorize(Core::Colour::Default::Green)}"
                    Core::Notification.runningProcess(message % {selection.name.colorize(Core::Colour::Default::Green), software})
                end

            end

        end

    end

end
