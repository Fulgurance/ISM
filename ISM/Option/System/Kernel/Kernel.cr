module ISM

    module Option

        class System

            class Kernel < CommandLine::Option

                module Default

                    ShortText = "-k"
                    LongText = "kernel"
                    Description = "Manage the selected kernel configuration"
                    Options = Array(CommandLine::Option){
                        Kernel::Enable.new,
                        Kernel::Disable.new,
                        Kernel::Search.new
                    }
                    UnknownOptionText = "Unknown kernel option command: %s"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options)
                end

                # Routes the kernel subcommand, or lists the available actions.
                # Example: ism system kernel enable CONFIG_USB starts Enable.
                def start
                    action = ARGV[2]?

                    if !action
                        showHelp
                        return
                    end

                    option = @options.find do |entry|
                        action == entry.shortText || action == entry.longText
                    end

                    if option
                        option.start
                    else
                        puts (Default::UnknownOptionText % {action}).colorize(ISM::Core::Colour::Default::Red)
                        showHelp
                        Ism.exitProgram(code: 1)
                    end
                end

                abstract class Change < CommandLine::Option

                    @usage : String
                    @enabled : Bool

                    def initialize(shortText : String, longText : String, description : String, @usage : String, @enabled : Bool)
                        super(shortText: shortText, longText: longText, description: description)
                    end

                    # Accepts exactly one kernel symbol and shares validation between both actions.
                    def start
                        symbol = ARGV[3]?

                        if ARGV.size == 4 && symbol
                            unless Ism.changeKernelConfigurationOption(symbol: symbol, enabled: @enabled)
                                Ism.exitProgram(code: 1)
                            end
                        else
                            showHelp
                            puts @usage

                            if symbol
                                Ism.exitProgram(code: 1)
                            end
                        end
                    end

                end

            end

        end

    end

end
