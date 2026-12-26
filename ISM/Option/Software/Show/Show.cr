module ISM
    module Option
        class Software
            class Show < CommandLine::Option
                alias View = Core::Display
                alias Paint = Core::Colour::Default

                def initialize
                    super(shortText: Default::ShortText, longText: Default::LongText,
                          description: Default::Description, usage: Default::Usage,
                          examples: Default::Examples, minimumArguments: 1, subjectFirst: true)
                end

                def start
                    software = ShowPatches.resolve(request: ARGV[1])
                    available = Ism.softwares.find { |item| item.fullName == software.fullName }

                    installed = Ism.installedSoftwares.select { |item| item.fullName == software.fullName }
                    puts
                    Core::Notification::CatalogueDisplay.title(software: software)
                    puts
                    Core::Interface.paragraph(text: software.description)
                    puts
                    View.field(label: Default::Architecture, value: software.architectures.join(", "), colour: Paint::White)
                    View.field(label: Default::Website, value: software.website, colour: Paint::White)
                    puts

                    if available
                        View.field(label: Default::Available, value: available.versions.sort_by { |item| item.versionRank }.reverse.map(&.version).join("   "), colour: Paint::White)
                    end

                    if installed.empty?
                        View.field(label: Search::Default::Installed, value: Search::Default::Absent, colour: Paint::DarkGray)
                    end

                    installed.each do |record|
                        active = record.options.select(&.active).map(&.name)

                        value = record.version

                        unless active.empty?
                            value += "    " + active.join(", ") + Default::EnabledSuffix
                        end

                        View.field(label: Search::Default::Installed, value: value, colour: Paint::Green)
                    end

                    Default::Roles.each do |key, label|
                        entries = software.declarations(key).map { |name, fields| name }

                        unless entries.empty?
                            View.field(label: label, value: entries.join(", "), colour: Paint::Purple)
                        end
                    end

                    unless software.options.empty?
                        View.heading(text: Default::Options)

                        software.options.each do |option|
                            state = Core::Interface::Default::Off
                            colour = Paint::DarkGray

                            if option.active
                                state = Core::Interface::Default::On
                                colour = Paint::Green
                            end

                            label = Core::Display.safe(text: option.name)
                            description = Core::Display.safe(text: option.description)
                            span = Math.max(Core::Interface::Default::LabelWidth, Core::Interface.size(text: label) + Core::Interface::Default::ColumnGap)

                            if span + Default::StateWidth + Core::Interface::Default::Margin.size < Core::Interface.width
                                prefix = Core::Interface.pad(text: label, width: span) + state.colorize(colour).to_s
                                Core::Interface.field(label: prefix, value: description, span: span + Default::StateWidth)
                            else
                                View.field(label: label, value: state, colour: colour)
                                Core::Interface.paragraph(text: description)
                            end
                        end
                    end

                    software.optionGroups.each do |group|
                        limits = Default::Selector % {group.minimum, group.maximumText, group.defaultOption.presence || Core::Interface::Default::None}
                        View.field(label: group.name, value: limits + group.options.join(", "), colour: Paint::Purple)
                    end

                    software.uniqueDependencies.each do |choices|
                        choices.each do |choice|
                            colour = Paint::White

                            if software.uniqueDependencyIsEnabled(dependency: choice)
                                colour = Paint::Green
                            end
                            View.field(label: Default::Choices, value: choice, colour: colour)
                        end
                    end

                    patches = PatchInformation.files(directory: PatchInformation.localDirectory(software: software))

                    unless patches.empty?
                        View.heading(text: Default::Patches)
                        Core::Interface.field(label: Default::Local, value: Core::Interface.hint(text: Default::Inspect % {patches.size, View.safe(text: software.fullVersionName)}, colour: Paint::Amber))
                    end

                    puts
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: Core::ExitCode::SoftwareNotFound)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
