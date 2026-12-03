module ISM

    class CommandLine

        class Option

            module Default

                Padding = "  "

            end

            property shortText : String
            property longText : String
            property description : String
            property options : Array(CommandLine::Option)

            def initialize(@shortText, @longText, @description, @options = Array(CommandLine::Option).new)
            end

            def start
            end

            def showHelp
                puts @description

                if @options.size > 0
                    shortTextArray = @options.map { |entry| entry.shortText}
                    longTextArray = @options.map { |entry| entry.longText}

                    highestShortTextSize = shortTextArray.max_by { |entry| entry.size }
                    highestLongTextSize = longTextArray.max_by { |entry| entry.size }

                    @options.each do |option|

                        shortTextPadding = Default::Padding
                        longTextPadding = Default::Padding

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

                rescue exception
                    ISM::Error.show(className: "ISM::CommandLine::Option",
                                    functionName: "showHelp",
                                    errorTitle: "Execution failure",
                                    error: "Failed to execute the function",
                                    exception: exception)
            end

        end

    end

end
