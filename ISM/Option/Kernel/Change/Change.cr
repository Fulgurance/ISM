module ISM
    module Option
        class Kernel
            # Both kernel actions validate a single symbol before changing its state.
            abstract class Change < CommandLine::Option

                def initialize(shortText : String, longText : String, description : String,
                               usage : String, examples : Array(String), @enabled : Bool)
                    super(shortText: shortText, longText: longText, description: description, usage: usage, examples: examples, minimumArguments: 1)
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
