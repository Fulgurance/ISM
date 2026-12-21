module ISM

    module Option

        class System

            class Kernel < CommandLine::Option

                module Default

                    ShortText = "-k"
                    LongText = "kernel"
                    Description = "Manage the selected kernel configuration."
                    Usage = "#{CommandLine::Default::Name} kernel [command]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} kernel search CONFIG_USB",
                        "#{CommandLine::Default::Name} kernel enable CONFIG_BTRFS_FS"
                    }
                    Options = Array(CommandLine::Option){
                        Kernel::Enable.new,
                        Kernel::Disable.new,
                        Kernel::Search.new
                    }
                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            Default::Options,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                # Both kernel actions validate a single symbol before changing its state.
                abstract class Change < CommandLine::Option

                    def initialize(shortText : String, longText : String, description : String,
                                   usage : String, examples : Array(String), @enabled : Bool)
                        super(shortText, longText, description, usage: usage, examples: examples, minimumArguments: 1)
                    end

                    def start
                        if !Ism.changeKernelConfigurationOption(symbol: ARGV[2], enabled: @enabled)
                            Ism.exitProgram(code: ISM::Core::ExitCode::KernelConfigurationFailure)
                        end
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end

            end

        end

    end

end
