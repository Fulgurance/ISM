module ISM

    module Option

        class Version < CommandLine::Option

            module Default

                ShortText = "-v"
                LongText = "version"
                Description = "Show and manage the #{CommandLine::Default::Name} version"
                Options = [ Option::Version::Show.new,
                            Option::Version::Switch.new]

            end

            def initialize
                super(  Default::ShortText,
                        Default::LongText,
                        Default::Description,
                        Default::Options)
            end

            def start
                if ARGV.size == 1
                    showHelp
                else
                    matchingOption = false

                    @options.each_with_index do |argument, index|
                        if ARGV[1] == argument.shortText || ARGV[1] == argument.longText
                            matchingOption = true
                            @options[index].start
                            break
                        end
                    end

                    if !matchingOption
                        puts "#{ISM::Core::Notification::Default::ErrorUnknowArgument.colorize(ISM::Core::Colour::Default::Yellow)}" + "#{ARGV[0].colorize(ISM::Core::Colour::Default::White)}"
                        puts    "#{ISM::Core::Notification::Default::ErrorUnknowArgumentHelp1.colorize(ISM::Core::Colour::Default::White)}" +
                                "#{ISM::Core::Notification::Default::ErrorUnknowArgumentHelp2.colorize(ISM::Core::Colour::Default::Green)}" +
                                "#{ISM::Core::Notification::Default::ErrorUnknowArgumentHelp3.colorize(ISM::Core::Colour::Default::White)}"
                    end
                end
            end

        end
        
    end

end
