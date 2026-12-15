module ISM

    module Option

        class Port

            class Search < CommandLine::Option

                module Default

                    ShortText = "-s"
                    LongText = "search"
                    Description = "Search registered ports by full or partial name."
                    Usage = "#{CommandLine::Default::Name} port search [portname]"
                    Examples = Array(String){"#{CommandLine::Default::Name} port search Web"}
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    NameText = "Name:"
                    UrlText = "Url:"
                    TypeText = "Type:"
                    LocalPortText = "Local port"
                    LocalPathText = "Path:"
                    AvailableSoftwareText = "Available %s:"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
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
                            puts "#{Default::NoMatchFound}#{ARGV[2].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            matchingPortArray.each_with_index do |port, index|

                                if port.local?
                                    name = port.colouredDisplayName
                                else
                                    name = port.name.colorize(ISM::Core::Colour::Default::PortName).to_s
                                end

                                nameField = "#{Default::NameText.colorize(ISM::Core::Colour::Default::White)} #{name}"
                                urlField = "#{Default::UrlText.colorize(ISM::Core::Colour::Default::White)} #{port.url.colorize(ISM::Core::Colour::Default::Green)}"
                                softwareCount = port.softwareNumber
                                softwareNoun = ISM::Core::Notification.softwareCountNoun(count: softwareCount)
                                availableSoftwareLabel = Default::AvailableSoftwareText % {softwareNoun}
                                availableSoftwareField = "#{availableSoftwareLabel.colorize(ISM::Core::Colour::Default::White)} #{softwareCount}"

                                puts nameField
                                if port.local?
                                    puts "#{Default::TypeText.colorize(ISM::Core::Colour::Default::White)} #{Default::LocalPortText.colorize(ISM::Core::Colour::Default::PortName)}"
                                    puts "#{Default::LocalPathText.colorize(ISM::Core::Colour::Default::White)} #{port.colouredLocalPath}"
                                else
                                    puts urlField
                                end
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
