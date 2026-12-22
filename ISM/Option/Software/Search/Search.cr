module ISM
    module Option
        class Software
            class Search < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                alias UI = Core::Interface
                alias Paint = Core::Colour::Default

                def start
                    query = ARGV[2].downcase
                    matches = Ism.softwares.select { |item| item.name.downcase.includes?(query) }
                    Core::Display.heading(text: Default::Title)

                    if matches.empty?
                        UI.paragraph(text: UI::Default::NoMatch % ARGV[2])
                        suggest(query: query)
                        return
                    end

                    matches.sort_by! do |item|
                        priority = 1

                        if item.name.downcase == query
                            priority = 0
                        end

                        {priority, item.name.downcase, item.fullName}
                    end

                    installed = Ism.installedSoftwares.group_by(&.fullName)
                    UI.field(label: Default::Matches, value: matches.size)
                    puts

                    matches.each do |item|
                        info = item.greatestVersion
                        versions = installed[item.fullName]?.try(&.map(&.version)) || [] of String
                        status = Default::Absent
                        colour = Paint::DarkGray

                        unless versions.empty?
                            status = Default::Installed
                            colour = Paint::Green

                            unless versions == [info.version]
                                status += " " + versions.join(", ")
                            end
                        end

                        name = info.colouredFullVersionName
                        span = UI.width - UI::Default::Margin.size - status.size

                        if UI.size(text: name) + UI::Default::ColumnGap <= span
                            puts "  " + UI.pad(text: name, width: span) + status.colorize(colour).to_s
                        else
                            Core::Notification::CatalogueDisplay.title(software: info)
                            UI.field(label: UI::Default::Status, value: status, colour: colour)
                        end

                        UI.paragraph(text: info.description)
                        puts
                    end

                    example = matches.first
                    Core::Display.field(label: UI::Default::Details, value: Default::Hint % example.name, colour: Paint::Green)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def suggest(*, query : String)
                    if query.size < Default::MinimumLength
                        return
                    end

                    best = Default::Distance + 1
                    candidate = String.new

                    Ism.softwares.each do |item|
                        if (item.name.size - query.size).abs < best
                            distance = Levenshtein.distance(string1: query, string2: item.name.downcase)

                            if distance < best
                                candidate = item.name
                                best = distance
                            end
                        end
                    end

                    unless candidate.empty?
                        puts
                        Core::Display.field(label: Default::Suggestion, value: candidate, colour: Paint::Green)
                        Core::Display.field(label: Default::Again, value: Default::Retry % candidate, colour: Paint::Green)
                    end

                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
