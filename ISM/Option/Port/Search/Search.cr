module ISM
    module Option
        class Port
            class Search < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                alias View = ISM::Core::Display
                alias Paint = ISM::Core::Colour::Default

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        matchingPortArray = Array(ISM::Port).new

                        Ism.ports.each do |port|
                            if port.name.downcase.includes?(ARGV[2].downcase)
                                matchingPortArray << port
                            end
                        end

                        View.heading(text: Default::Heading)

                        if matchingPortArray.empty?
                            Core::Interface.paragraph(text: Core::Interface::Default::NoMatch % ARGV[2])
                        else
                            widths = View.widths(Math.max(20, matchingPortArray.max_of(&.name.size)), 11, 8, 9)
                            puts
                            View.row(widths, {"Port", "Source", "State", "Packages"}, {Paint::Green, Paint::White, Paint::White, Paint::White})
                            puts
                            matchingPortArray.each do |port|
                                View.row(widths, {port.name, port.local? ? "Local" : "Remote", "Open", port.softwareNumber},
                                         {Paint::PortName, Paint::White, Paint::Green, Paint::Amber})
                            end
                            View.heading("Sources")
                            matchingPortArray.each do |port|
                                View.field(label: port.name, value: port.url, colour: Paint::Lavender)
                                puts
                            end
                        end

                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
