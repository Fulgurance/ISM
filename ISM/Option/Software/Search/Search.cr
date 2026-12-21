module ISM

    module Option

        class Software

            class Search < CommandLine::Option

                module Default

                    ShortText = "-se"
                    LongText = "search"
                    Description = "Search for software by its full or partial name."
                    Usage = "#{CommandLine::Default::Name} software search [softwarename]"
                    Examples = Array(String){"#{CommandLine::Default::Name} software search python"}
                    NoMatchFound = "No match found with the database for "
                    NoMatchFoundAdvice = "Try synchronizing the port database."
                    None = "None"
                    TypeField = "Type: "
                    PortField = "Port: "
                    LocalPortPathField = "Local port path: "
                    NameField = "Name: "
                    DescriptionField = "Description: "
                    AvailablesArchitecturesField = "Available(s) architecture(s): "
                    WebsiteField = "Website: "
                    AvailablesVersionsField = "Available(s) Version(s): "
                    InstalledVersionField = "Installed Version(s): "
                    UniqueDependenciesField = "Unique dependencies setted: "
                    OptionsField = "Current options setted: "
                    OptionSelectorField = "%s, default: %s, minimum: %d, maximum: %s"
                    LocalPatchesField = "Current local patches: "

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
                        matchingSoftwaresArray = Array(ISM::AvailableSoftware).new

                        #Need improvement by using directly getRequestedSoftwares(list : Array(String), allowSearchByNameOnly = false)
                        Ism.softwares.each do |software|
                            if software.name.includes?(ARGV[2]) || software.name.downcase.includes?(ARGV[2])
                                matchingSoftwaresArray << software
                            end
                        end

                        if matchingSoftwaresArray.empty?
                            puts "#{Default::NoMatchFound}#{ARGV[2].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            puts "\n"

                            matchingSoftwaresArray.each_with_index do |software, index|
                                greatestVersion = software.greatestVersion

                                #TYPE
                                puts    "#{Default::TypeField}#{(greatestVersion.type).colorize(ISM::Core::Colour::Default::Magenta)}"
                                #PORT
                                port = Ism.ports.find { |entry| entry.name == greatestVersion.port }
                                puts    "#{Default::PortField}#{ISM::Port.colouredDisplayName(name: greatestVersion.port, remoteColour: ISM::Core::Colour::Default::PortName)}"

                                if port && port.local?
                                    puts "#{Default::LocalPortPathField.colorize(ISM::Core::Colour::Default::White).to_s}#{port.colouredLocalPath}"
                                end
                                #NAME
                                puts    "#{Default::NameField}#{greatestVersion.name.colorize(ISM::Core::Colour::Default::Green)}"
                                #DESCRIPTION
                                puts    "#{Default::DescriptionField}#{greatestVersion.description.colorize(ISM::Core::Colour::Default::Green)}"

                                {"COMPONENTS" => "Components", "PROVIDES" => "Implementations"}.each do |key, label|
                                    entries = greatestVersion.declarations(key).map do |name, fields|
                                        fields["version"]?.try { |version| "#{name} /#{version}/" } || name
                                    end
                                    unless entries.empty?
                                        puts "#{label}: #{entries.join(", ").colorize(ISM::Core::Colour::Default::BrightMagenta)}"
                                    end
                                end

                                #ARCHITECTURE
                                architecturesText = greatestVersion.architectures.join(" | ")

                                if architecturesText.empty?
                                    architecturesText = Default::None
                                end
                                puts    "#{Default::AvailablesArchitecturesField}#{architecturesText.colorize(ISM::Core::Colour::Default::Amber)}"

                                #WEBSITE
                                puts    "#{Default::WebsiteField}#{greatestVersion.website.colorize(ISM::Core::Colour::Default::Green)}"

                                #AVAILABLE VERSIONS
                                versionArray = software.versions.sort { |a, b| SemanticVersion.parse(a.version) <=> SemanticVersion.parse(b.version) }

                                versionsText = versionArray.join(" | ") do |version|
                                    version.version.colorize(ISM::Core::Colour::Default::Green)
                                end

                                puts    "#{Default::AvailablesVersionsField}#{versionsText}"

                                #INSTALLED VERSIONS
                                installedVersionText = String::Builder.new

                                versionArray = Ism.installedSoftwares.select { |entry| software.fullName == entry.fullName}.sort { |a, b| SemanticVersion.parse(a.version) <=> SemanticVersion.parse(b.version) }

                                versionArray.each do |installed|

                                    installedVersionText << "#{"\n\t| ".colorize(ISM::Core::Colour::Default::Green)}"

                                    #TO DO
                                    #.colorize(ISM::Core::Colour::Default::SoftRed).back(ISM::Core::Colour::Default::Green).bold
                                    installedVersionText << "#{installed.version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}"

                                    installedVersionText << " { "

                                    if installed.options.empty?
                                        installedVersionText << "#{"#{CommandLine::Default::NoOptionText} ".colorize(ISM::Core::Colour::Default::DarkGray)}"
                                    end

                                    installed.options.each do |option|

                                        if option.active
                                            installedVersionText << "#{option.name.colorize(ISM::Core::Colour::Default::Red)}"
                                        else
                                            installedVersionText << "#{option.name.colorize(ISM::Core::Colour::Default::Blue)}"
                                        end

                                        installedVersionText << " "
                                    end

                                    installedVersionText << "}"

                                end

                                if installedVersionText.bytesize == 0
                                    installedVersionText << "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}"
                                end

                                puts    "#{Default::InstalledVersionField}#{installedVersionText.to_s.colorize(ISM::Core::Colour::Default::Green)}"

                                optionsText = String::Builder.new

                                greatestVersion.options.each do |option|

                                    if !greatestVersion.optionGroups.any? { |group| group.options.includes?(option.name) }
                                        optionsText << "\n[#{option.active ? "*".colorize(ISM::Core::Colour::Default::Green) : " "}] #{option.name.colorize(ISM::Core::Colour::Default::Green)}: #{option.description}"
                                    end
                                end

                                #UNIQUE DEPENDENCIES
                                uniqueDependenciesSettedText = String::Builder.new

                                greatestVersion.uniqueDependencies.each do |uniqueGroup|

                                    uniqueDependenciesSettedText << "\n\t"

                                    uniqueGroup.each_with_index do |dependency, index|

                                        uniqueDependenciesSettedText << "#{dependency.colorize(greatestVersion.uniqueDependencyIsEnabled(dependency) ? ISM::Core::Colour::Default::SoftRed : ISM::Core::Colour::Default::DarkGray)}"

                                        if index+1 < uniqueGroup.size
                                            uniqueDependenciesSettedText << " | "
                                        end

                                    end

                                end

                                puts    "#{Default::UniqueDependenciesField}#{(uniqueDependenciesSettedText.bytesize == 0 ? "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}" : uniqueDependenciesSettedText.to_s)}"

                                #OPTIONS
                                optionGroupText = String::Builder.new

                                greatestVersion.optionGroups.each do |group|
                                    fallback = group.defaultOption.empty? ? Default::None : group.defaultOption
                                    title = Default::OptionSelectorField % {group.name, fallback, group.minimum, group.maximumText}

                                    optionGroupText << "\n[#{title.colorize(ISM::Core::Colour::Default::SoftRed)}] ("

                                    group.options.each_with_index do |member, index|
                                        optionGroupText << "#{member.colorize(ISM::Core::Colour::Default::Green)}"

                                        if index+1 < group.options.size
                                            optionGroupText << " | "
                                        else
                                            optionGroupText << ")\n"
                                        end
                                    end

                                    greatestVersion.options.each do |option|

                                        if group.options.includes?(option.name)
                                            optionGroupText << "\t[#{option.active ? "*".colorize(ISM::Core::Colour::Default::Green) : " "}] #{option.name.colorize(ISM::Core::Colour::Default::Green)}: #{option.description}\n"
                                        end

                                    end

                                end

                                if optionsText.bytesize == 0 && optionGroupText.bytesize == 0
                                    optionSettedText = "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}"
                                else
                                    optionSettedText = "#{optionsText.to_s}#{optionGroupText.to_s}"
                                end

                                puts    "#{Default::OptionsField}#{optionSettedText}"

                                #LOCAL PATCHES
                                localPatchesText = String::Builder.new

                                directory = PatchInformation.localDirectory(software: greatestVersion)

                                PatchInformation.files(directory: directory).each do |patchName|
                                    localPatchesText << "#{"\n\t| ".colorize(ISM::Core::Colour::Default::Green)}#{patchName.colorize(ISM::Core::Colour::Default::SoftRed)}"
                                end

                                if localPatchesText.bytesize == 0
                                    localPatchesText << "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}"
                                end

                                puts    "#{Default::LocalPatchesField}#{localPatchesText.to_s}"

                                if index < matchingSoftwaresArray.size-1
                                    ISM::Core::Notification.separator
                                end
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
