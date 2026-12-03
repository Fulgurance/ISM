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

                shortTextArray = Ism.options.map { |entry| entry.shortText}
                longTextArray = Ism.options.map { |entry| entry.longText}

                highestShortTextSize = shortTextArray.max_by { |entry| entry.size }
                highestLongTextSize = longTextArray.max_by { |entry| entry.size }

                Ism.options.each do |option|

                    shortTextPadding = CommandLine::Option::Default::Padding
                    longTextPadding = CommandLine::Option::Default::Padding

                    limit = (highestShortTextSize.size - option.shortText.size)

                    (1..limit).each do
                        shortTextPadding += " "
                    end

                    limit = (highestLongTextSize.size - option.longText.size)

                    (1..limit).each do
                        longTextPadding += " "
                    end

                    puts    " #{option.shortText.colorize(ISM::Core::Colour::Default::White)}#{shortTextPadding}" +
                            "#{option.longText.colorize(ISM::Core::Colour::Default::White)}#{longTextPadding}" +
                            "#{option.description.colorize(ISM::Core::Colour::Default::Green)}"
                end
            end

        end
        
    end

end
