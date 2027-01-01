module ISM

    module Option

        class Software

            class Show < CommandLine::Option

                alias View = Core::Display
                alias Catalogue = Core::Notification::CatalogueDisplay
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
                    versions = installed.map(&.version)

                    puts
                    Catalogue.summary(software: software, versions: versions)
                    puts
                    Catalogue.heading(label: Default::SoftwareLabel)
                    field(label: Default::Architecture, value: software.architectures.join(", "), colour: Paint::ConfigurationTypes["port"])
                    field(label: Default::Website, value: software.website, colour: Paint::ConfigurationTypes["address"])
                    puts
                    Catalogue.heading(label: Default::Versions)

                    if available
                        choices = available.versions.sort_by(&.versionRank).reverse.map(&.version)

                        availableVersions(choices: choices, installed: versions)
                    end

                    if installed.empty?
                        field(label: Catalogue::Default::Installed, value: Catalogue::Default::Absent, colour: Catalogue::Default::Inactive)
                    end

                    installed.each do |record|
                        active = record.options.select(&.active).map(&.name)

                        field(label: Catalogue::Default::Installed, value: record.version, colour: Paint::Green)

                        unless active.empty?
                            field(label: Default::BuiltWith, value: active.join(", "), colour: Paint::Green)
                        end
                    end

                    Default::Roles.each do |key, label|
                        entries = software.declarations(key).map { |name, fields| name }

                        unless entries.empty?
                            field(label: label, value: entries.join(", "), colour: Paint::Purple)
                        end
                    end

                    unless software.options.empty?
                        puts
                        Catalogue.heading(label: Default::Options, count: Default::EnabledCount % software.options.count(&.active))

                        software.options.each do |option|
                            state = Core::Interface::Default::Off
                            colour = Paint::SoftRed

                            if option.active
                                state = Core::Interface::Default::On
                                colour = Paint::Green
                            end

                            label = Core::Display.safe(text: option.name)
                            description = Core::Display.safe(text: option.description)
                            span = Math.max(Default::FieldWidth, Core::Interface.size(text: label) + Core::Interface::Default::ColumnGap)

                            if span + Default::StateWidth + Core::Interface::Default::Margin.size < Core::Interface.width
                                prefix = Core::Interface.pad(text: label, width: span) + state.colorize(colour).to_s
                                Core::Interface.field(label: prefix, value: description, span: span + Default::StateWidth)
                            else
                                field(label: label, value: state, colour: colour)
                                Core::Interface.paragraph(text: description)
                            end
                        end
                    end

                    software.optionGroups.each do |group|
                        limits = Default::Selector % {group.minimum, group.maximumText, group.defaultOption.presence || Core::Interface::Default::None}
                        field(label: group.name, value: limits + group.options.join(", "), colour: Paint::Purple)
                    end

                    software.uniqueDependencies.each do |choices|
                        choices.each do |choice|
                            colour = Paint::White

                            if software.uniqueDependencyIsEnabled(dependency: choice)
                                colour = Paint::Green
                            end

                            field(label: Default::Choices, value: choice, colour: colour)
                        end
                    end

                    patches = PatchInformation.files(directory: PatchInformation.localDirectory(software: software))

                    unless patches.empty?
                        puts
                        Catalogue.heading(label: Default::Patches)
                        Core::Interface.field(label: Default::Local, value: Core::Interface.hint(text: Default::Inspect % {patches.size, View.safe(text: software.fullVersionName)}, colour: Paint::Amber))
                    end

                    puts
                rescue exception : ArgumentError
                    Core::Notification.error(message: exception.message.to_s, error: nil)
                    Ism.exitProgram(code: Core::ExitCode::SoftwareNotFound)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def field(label, value, colour)
                    Core::Interface.field(label: View.safe(text: label), value: View.safe(text: value), colour: colour, span: Default::FieldWidth)
                rescue failure
                    ISM::Error.propagate(failure)
                end

                private def availableVersions(choices, installed)
                    margin = Core::Interface::Default::Margin
                    prefix = margin + Default::Available.ljust(Default::FieldWidth)
                    indent = " " * prefix.size
                    width = Core::Interface.width - prefix.size
                    line = ""

                    choices.each_with_index do |version, index|
                        colour = installed.includes?(version) ? Paint::Green : Paint::White
                        suffix = index == choices.size - 1 ? "" : ","

                        View.wrap(text: View.safe(text: version) + suffix, width: width).each do |part|
                            if !line.empty? && Core::Interface.size(text: line) + 1 + Core::Interface.size(text: part) > width
                                puts prefix + line

                                prefix = indent
                                line = ""
                            end

                            unless line.empty?
                                line += " "
                            end

                            line += part.colorize(colour).to_s
                        end
                    end

                    puts prefix + line
                rescue failure
                    ISM::Error.propagate(failure)
                end
            end
        end
    end
end
