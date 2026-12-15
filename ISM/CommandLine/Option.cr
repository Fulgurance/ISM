module ISM

    class CommandLine

        class Option

            module Default

                Padding = "  "

            end

            getter shortText : String
            getter longText : String
            getter description : String
            getter options : Array(CommandLine::Option)

            def initialize(@shortText, @longText, @description, @options = Array(CommandLine::Option).new)
            end

            def start
            end

            def showHelp
                puts @description

                if @options.size > 0
                    shortWidth = @options.max_of { |option| option.shortText.size }
                    longWidth = @options.max_of { |option| option.longText.size }

                    @options.each do |option|
                        shortTextPadding = "#{Default::Padding}#{" " * (shortWidth - option.shortText.size)}"
                        longTextPadding = "#{Default::Padding}#{" " * (longWidth - option.longText.size)}"

                        puts    " #{option.shortText.colorize(ISM::Core::Colour::Default::White)}#{shortTextPadding}#{option.longText.colorize(ISM::Core::Colour::Default::White)}#{longTextPadding}#{option.description.colorize(ISM::Core::Colour::Default::Green)}"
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
