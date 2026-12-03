module ISM

    module Option

        class Port

            class Search < CommandLine::Option

                module Default

                    ShortText = "-s"
                    LongText = "search"
                    Description = "Search for a port in the database"
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    NameText = "Name:"
                    UrlText = "Url:"
                    AvailableSoftwareText = "Available software:"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        matchingPortArray = Array(ISM::Port).new

                        Ism.ports.each do |port|
                            if port.name.includes?(ARGV[2]) || port.name.downcase.includes?(ARGV[2])
                                matchingPortArray << port
                            end
                        end

                        if matchingPortArray.empty?
                            puts Default::NoMatchFound + "#{ARGV[2].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            matchingPortArray.each_with_index do |port, index|

                                nameField = "#{Default::NameText.colorize(ISM::Core::Colour::Default::Green)} #{port.name.colorize(ISM::Core::Colour::Default::PortName)}"
                                urlField = "#{Default::UrlText.colorize(ISM::Core::Colour::Default::Green)} #{port.url}"
                                availableSoftwareField = "#{Default::AvailableSoftwareText.colorize(ISM::Core::Colour::Default::Green)} #{port.softwareNumber}"

                                puts nameField
                                puts urlField
                                puts availableSoftwareField

                                if index < matchingPortArray.size-1
                                    ISM::Core::Notification.separator
                                end

                            end
                        end

                    end
                end

            end

        end

    end

end
