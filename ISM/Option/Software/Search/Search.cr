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

                property releaseSnapshot : Proc(Nil)?

                def start
                    query = ARGV[2].downcase
                    matches = Ism.softwares.select { |item| item.name.downcase.includes?(query) }

                    if matches.empty?
                        Core::Display.heading(text: Default::Title)
                        UI.paragraph(text: UI::Default::NoMatch % Core::Display.safe(text: ARGV[2]))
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
                    versionsByMatch = matches.map(&.greatestVersion)

                    @releaseSnapshot.try(&.call)

                    label = matches.size == 1 ? Default::SingleMatch : Default::Matches

                    puts
                    puts "  #{Default::Title.colorize(Paint::Green)}    #{matches.size} #{label.downcase}"
                    puts

                    matches.each_with_index do |item, index|
                        info = versionsByMatch[index]
                        versions = installed[item.fullName]?.try(&.map(&.version)) || [] of String
                        status = Default::Absent
                        colour = Default::Inactive

                        unless versions.empty?
                            status = Default::Installed
                            colour = Paint::Green

                            unless versions == [info.version]
                                status += " " + versions.join(", ")
                            end
                        end

                        frame(software: info, status: status, colour: colour)
                        puts
                    end

                    example = matches.first
                    Core::Display.field(label: UI::Default::Details, value: Default::Hint % example.name, colour: Paint::Green)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def band(text : String, width : Int32, background : Core::Colour::Value)
                    margin = " " * Core::InstallationOutput::Default::ViewSideMargin
                    padding = " " * Math.max(0, width - UI.size(text: text))
                    puts margin + (text + padding).colorize.back(background).to_s
                rescue failure
                    ISM::Error.propagate(failure)
                end

                private def frame(software, status : String, colour : Core::Colour::Value)
                    width = UI.width - 2 * Core::InstallationOutput::Default::ViewSideMargin
                    content = width - 2
                    name = software.colouredFullVersionName
                    state = Core::Display.safe(text: status)
                    gap = content - UI.size(text: name) - UI.size(text: state)

                    if gap >= UI::Default::ColumnGap
                        band(text: " #{name}#{" " * gap}#{state.colorize(colour)}", width: width, background: Paint::FrameTitleBackground)
                    else
                        parts = { {"@#{software.port}", Paint::PortName}, {":", Paint::White}, {software.name, Paint::Green}, {" /", Paint::White}, {software.version, Paint::SoftwareVersion}, {"/", Paint::White}}
                        line = ""

                        parts.each do |part, paint|
                            part.each_grapheme do |character|
                                value = character.to_s

                                if UI.size(text: line) + UI.size(text: value) > content
                                    band(text: " " + line, width: width, background: Paint::FrameTitleBackground)
                                    line = ""
                                end

                                line += value.colorize(paint).to_s
                            end
                        end

                        band(text: " " + line, width: width, background: Paint::FrameTitleBackground)
                        Core::Display.wrap(text: state, width: content).each do |part|
                            indent = " " * (width - 1 - UI.size(text: part))
                            band(text: indent + part.colorize(colour).to_s, width: width, background: Paint::FrameTitleBackground)
                        end
                    end

                    description = Core::Display.safe(text: software.description)

                    UI.lines(text: description, space: content).each do |line|
                        Core::Display.wrap(text: line, width: content).each do |part|
                            band(text: " " + part.colorize(Paint::White).to_s, width: width, background: Paint::BuildOutputBackground)
                        end
                    end
                rescue failure
                    ISM::Error.propagate(failure)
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
