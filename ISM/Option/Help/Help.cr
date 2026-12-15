module ISM

    module Option

        class Help < CommandLine::Option

            module Default

                ShortText = "-h"
                LongText = "help"
                Description = "Show help for #{CommandLine::Default::Name}"

            end

            def initialize
                super(  Default::ShortText,
                        Default::LongText,
                        Default::Description)
            end

            def start
                puts CommandLine::Default::Title

                shortWidth = Ism.options.max_of { |option| option.shortText.size }
                longWidth = Ism.options.max_of { |option| option.longText.size }

                Ism.options.each do |option|
                    shortTextPadding = "#{CommandLine::Option::Default::Padding}#{" " * (shortWidth - option.shortText.size)}"
                    longTextPadding = "#{CommandLine::Option::Default::Padding}#{" " * (longWidth - option.longText.size)}"

                    puts    " #{option.shortText.colorize(ISM::Core::Colour::Default::White)}#{shortTextPadding}#{option.longText.colorize(ISM::Core::Colour::Default::White)}#{longTextPadding}#{option.description.colorize(ISM::Core::Colour::Default::Green)}"
                end
            end

        end
        
    end

end
