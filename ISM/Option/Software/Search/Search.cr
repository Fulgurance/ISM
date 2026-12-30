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
                alias Catalogue = Core::Notification::CatalogueDisplay

                property releaseSnapshot : Proc(Nil)?

                def start
                    query = ARGV[2].downcase
                    matches = Ism.softwares.select { |item| item.name.downcase.includes?(query) }

                    matches.sort_by! do |item|
                        priority = 1

                        if item.name.downcase == query
                            priority = 0
                        end

                        {priority, item.name.downcase, item.fullName}
                    end

                    installed = Ism.installedSoftwares.group_by(&.fullName)
                    versionsByMatch = matches.map(&.greatestVersion)

                    label = matches.size == 1 ? Default::SingleMatch : Default::Matches

                    @releaseSnapshot.try(&.call)

                    puts
                    Catalogue.heading(label: Default::Title, detail: ARGV[2], count: "#{matches.size} #{label.downcase}")
                    puts

                    if matches.empty?
                        UI.paragraph(text: UI::Default::NoMatch % Core::Display.safe(text: ARGV[2]))
                        suggest(query: query)
                        return
                    end

                    matches.each_with_index do |item, index|
                        info = versionsByMatch[index]
                        versions = installed[item.fullName]?.try(&.map(&.version)) || [] of String

                        Catalogue.summary(software: info, versions: versions)
                        puts
                    end

                    example = matches.first

                    Core::Display.field(label: UI::Default::Details, value: Default::Hint % example.name, colour: Core::Colour::Default::Green)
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
                        Core::Display.field(label: Default::Suggestion, value: candidate, colour: Core::Colour::Default::Green)
                        Core::Display.field(label: Default::Again, value: Default::Retry % candidate, colour: Core::Colour::Default::Green)
                    end

                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
