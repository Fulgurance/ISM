module ISM

    module Option

        class System

            class Kernel

                class Search < CommandLine::Option

                    module Default

                        ShortText = "-s"
                        LongText = "search"
                        Description = "Search kernel symbols and show their descriptions, supported states and current values."
                        Usage = "#{CommandLine::Default::Name} kernel search [kerneloption]"
                        Examples = Array(String){
                            "#{CommandLine::Default::Name} kernel search CONFIG_USB",
                            "#{CommandLine::Default::Name} kernel search CONFIG_USB_XHCI_HCD"
                        }
                        NoKernelText = "Select a kernel before searching its symbols."
                        NoMatchesText = "No kernel symbols match %s."
                        IntegerValue = "decimal integer"
                        HexadecimalValue = "hexadecimal number"
                        StringValue = "string"
                        FailedSearchText = "Failed to search kernel symbols for %s."
                        NoDescriptionText = "No description provided by Kconfig."

                    end

                    alias View = ISM::Core::Display
                    alias Paint = ISM::Core::Colour::Default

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
                        argument = ARGV[2]?

                        if !argument
                            showHelp
                            return
                        end

                        query = argument.strip.upcase.lchop("CONFIG_")

                        if ARGV.size != 3 || query.empty?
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

                        puts
                        puts "  Kernel:      #{Ism.mainKernelName.colorize(Paint::Green)} #{Ism.mainKernelVersion.colorize(Paint::SoftRed)}"
                        puts
                        widths = View.widths(Math.max(32, names.max_of(&.size) + 7), 11, 16)
                        View.row(widths, {"Symbol", "Current", "Type"}, {Paint::Green, Paint::White, Paint::White})
                        puts
                        names.each do |name|
                            value, colour = View.kernelValue(catalog, name, values)
                            kind = catalog.editableValueKind(name: name)
                            type = if kind
                                       valueType(kind)
                                   elsif catalog.booleanOrTristate?(name: name)
                                       catalog.modular?(name: name) ? "tristate" : "boolean"
                                   else
                                       "unspecified"
                                   end
                            View.row(widths, {"CONFIG_#{name}", value, type}, {Paint::Purple, colour, Paint::White})
                            description = catalog.searchDescription(name: name).presence || Default::NoDescriptionText

                            View.wrap(View.safe(description), Math.max(2, Core::Notification.outputTerminalSize.first - 5)).each do |line|
                                puts "    #{line.colorize(Paint::DarkGray)}"
                            end
                            if catalog.transitional?(name: name)
                                puts "    Compatibility symbol (read-only)"
                            elsif !catalog.editableSymbol?(name: name) && !kind
                                puts "    Managed by Kconfig"
                            end
                        end
                        puts
                        puts "  #{"y  Built in".colorize(Paint::Green)}   #{"m  Module".colorize(Paint::Amber)}   #{"n  Disabled".colorize(Paint::DarkGray)}"
                        puts "  Modules require a tristate symbol and CONFIG_MODULES enabled."
                    rescue exception
                        showFailure(query: argument.to_s, reason: exception.message || exception.class.name)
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
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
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
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
