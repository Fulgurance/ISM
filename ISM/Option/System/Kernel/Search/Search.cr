module ISM

    module Option

        class System

            class Kernel

                class Search < CommandLine::Option

                    module Default

                        ShortText = "-s"
                        LongText = "search"
                        Description = "Search kernel symbols and show their descriptions, supported states and current values."
                        Usage = "#{CommandLine::Default::Name} system kernel search [kerneloption]"
                        Examples = Array(String){
                            "#{CommandLine::Default::Name} system kernel search CONFIG_USB",
                            "#{CommandLine::Default::Name} system kernel search CONFIG_USB_XHCI_HCD"
                        }
                        NoKernelText = "Select a kernel before searching its symbols."
                        NoMatchesText = "No kernel symbols match %s."
                        SymbolText = "Symbol: CONFIG_%s"
                        StatesLabel = "Supported states:"
                        StateSeparator = " | "
                        BooleanStates = "built-in (y) | disabled (n)"
                        TristateStates = "built-in (y) | module (m) with CONFIG_MODULES enabled | disabled (n)"
                        IntegerValue = "decimal integer"
                        HexadecimalValue = "hexadecimal number"
                        StringValue = "string"
                        ValueTypeLabel = "Value type:"
                        ValueOnlyText = "set a value"
                        HiddenStates = "Managed by Kconfig"
                        TransitionalStates = "Compatibility symbol (read-only)"
                        CurrentValueLabel = "Current value:"
                        CurrentBuiltIn = "built-in (y)"
                        CurrentModule = "module (m)"
                        CurrentDisabled = "disabled (n)"
                        CurrentUnset = "not set"
                        CurrentUnavailable = "unavailable (no saved configuration)"
                        DescriptionLabel = "Description:"
                        FailedSearchText = "Failed to search kernel symbols for %s."
                        NoDescriptionText = "No description provided by Kconfig."

                    end

                    def initialize
                        super(  Default::ShortText,
                                Default::LongText,
                                Default::Description,
                                usage: Default::Usage,
                                examples: Default::Examples,
                                minimumArguments: 1)
                    end

                    # Searches by symbol name, accepting both USB and CONFIG_USB.
                    def start
                        argument = ARGV[3]?

                        if !argument
                            showHelp
                            return
                        end

                        query = argument.strip.upcase.lchop("CONFIG_")
                        if ARGV.size != 4 || query.empty?
                            showHelp
                            Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                        end

                        if !Ism.kernelIsSelected
                            return showFailure(query: argument, reason: Default::NoKernelText)
                        end

                        catalog = Ism.selectedKernelOptionCatalog
                        names = catalog.searchSymbols(query: query)

                        if names.empty?
                            message = Default::NoMatchesText % {argument}
                            puts message.colorize(ISM::Core::Colour::Default::Red)
                            return
                        end

                        values = Ism.savedKernelOptionValues

                        names.each_with_index do |name, index|
                            if index > 0
                                Core::Notification.separator
                            end

                            showSymbol(catalog: catalog, name: name, values: values)
                        end
                    rescue exception
                        showFailure(query: argument.to_s, reason: exception.message || exception.class.name)
                    end


                    # Shows declared states, the saved value, and the kernel description.
                    private def showSymbol(catalog : KernelOptionCatalog, name : String, values : Hash(String, String)?)
                        Core::Notification.kernelResolutionMessage(message: Default::SymbolText % {name})
                        showSupportedStates(states: supportedStates(catalog: catalog, name: name))
                        showCurrentValue(value: currentValue(catalog: catalog, name: name, values: values))

                        kind = catalog.editableValueKind(name: name)
                        if kind
                            showField(label: Default::ValueTypeLabel, value: valueType(kind: kind), colour: ISM::Core::Colour::Default::Magenta)
                        end

                        description = catalog.searchDescription(name: name)
                        if description.empty?
                            showField(label: Default::DescriptionLabel, value: Default::NoDescriptionText,
                                      colour: ISM::Core::Colour::Default::DarkGray)
                        else
                            showField(label: Default::DescriptionLabel, value: description, colour: ISM::Core::Colour::Default::Green)
                        end
                    end

                    # Colours each supported state and leaves the pipe separators white.
                    private def showSupportedStates(states : String)
                        white = ISM::Core::Colour::Default::White
                        separator = Default::StateSeparator.colorize(white)
                        values = states.split(Default::StateSeparator).map do |state|
                            state.colorize(ISM::Core::Colour::Default::Amber).to_s
                        end

                        puts "#{Default::StatesLabel.colorize(white)} #{values.join(separator.to_s)}"
                    end

                    # Highlights just the saved value using the existing teal installation background.
                    private def showCurrentValue(value : String)
                        white = ISM::Core::Colour::Default::White
                        highlighted = " #{value} ".colorize(white).back(ISM::Core::Colour::Default::InstallationBandBackground)
                        puts "#{Default::CurrentValueLabel.colorize(white)} #{highlighted}"
                    end

                    # Keeps field names white while applying the caller's colour to the value.
                    private def showField(label : String, value : String, colour : Symbol | Colorize::ColorRGB)
                        title = label.colorize(ISM::Core::Colour::Default::White)
                        puts "#{title} #{value.colorize(colour)}"
                    end

                    # Decodes Boolean and tristate values from the saved configuration.
                    # With no configuration available the command cannot infer a current state.
                    private def currentValue(catalog : KernelOptionCatalog, name : String, values : Hash(String, String)?) : String
                        if !values
                            return Default::CurrentUnavailable
                        end

                        value = values[name]?
                        case value
                        when "y"
                            return Default::CurrentBuiltIn
                        when "m"
                            return Default::CurrentModule
                        when "n"
                            return Default::CurrentDisabled
                        when nil
                            if !catalog.transitional?(name: name) && catalog.booleanOrTristate?(name: name)
                                return Default::CurrentDisabled
                            end

                            return Default::CurrentUnset
                        else
                            return value
                        end
                    end

                    # A declaration describes possible states, subject to the selected configuration.
                    private def supportedStates(catalog : KernelOptionCatalog, name : String) : String
                        if catalog.transitional?(name: name)
                            return Default::TransitionalStates
                        end

                        if catalog.editableSymbol?(name: name)
                            if catalog.modular?(name: name)
                                return Default::TristateStates
                            end

                            return Default::BooleanStates
                        end

                        if catalog.editableValueKind(name: name)
                            return Default::ValueOnlyText
                        end

                        return Default::HiddenStates
                    end

                    # Uses the terminology displayed by the corresponding value-entry prompts.
                    private def valueType(kind : KernelOptionCatalog::Default::ValueKind) : String
                        case kind
                        when .integer?
                            return Default::IntegerValue
                        when .hexadecimal?
                            return Default::HexadecimalValue
                        else
                            return Default::StringValue
                        end
                    end

                    # Separates the failed search message from its reason with a blank line.
                    private def showFailure(query : String, reason : String)
                        red = ISM::Core::Colour::Default::Red
                        message = Default::FailedSearchText % {query}
                        label = Core::Notification::Default::ReasonLabel.colorize(ISM::Core::Colour::Default::White)

                        puts message.colorize(red)
                        puts
                        puts "#{label} #{reason.colorize(red)}"
                        Ism.exitProgram(code: ISM::Core::ExitCode::KernelSearchFailure)
                    end

                end

            end

        end

    end

end
