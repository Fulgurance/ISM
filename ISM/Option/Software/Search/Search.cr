module ISM

    module Option

        class Software

            class Search < CommandLine::Option

                module Default

                    ShortText = "-se"
                    LongText = "search"
                    Description = "Search for software"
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
                    OptionSelectorField = "Selector"
                    LocalPatchesField = "Current local patches: "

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
                        matchingSoftwaresArray = Array(ISM::AvailableSoftware).new

                        #Need improvement by using directly getRequestedSoftwares(list : Array(String), allowSearchByNameOnly = false)
                        Ism.softwares.each do |software|
                            if software.name.includes?(ARGV[2]) || software.name.downcase.includes?(ARGV[2])
                                matchingSoftwaresArray << software
                            end
                        end

                        if matchingSoftwaresArray.empty?
                            puts Default::NoMatchFound + "#{ARGV[2].colorize(ISM::Core::Colour::Default::Green)}"
                            puts Default::NoMatchFoundAdvice
                        else
                            puts "\n"

                            matchingSoftwaresArray.each_with_index do |software, index|
                                greatestVersion = software.greatestVersion

                                #TYPE
                                puts    Default::TypeField +
                                            "#{(greatestVersion.type).colorize(ISM::Core::Colour::Default::Magenta)}"
                                #PORT
                                port = Ism.ports.find { |entry| entry.name == greatestVersion.port }
                                puts    Default::PortField +
                                            "#{ISM::Port.colouredDisplayName(name: greatestVersion.port, remoteColour: ISM::Core::Colour::Default::PortName)}"

                                if port && port.local?
                                    puts Default::LocalPortPathField.colorize(ISM::Core::Colour::Default::White).to_s + port.colouredLocalPath
                                end
                                #NAME
                                puts    Default::NameField +
                                            "#{greatestVersion.name.colorize(ISM::Core::Colour::Default::Green)}"
                                #DESCRIPTION
                                puts    Default::DescriptionField +
                                            "#{greatestVersion.description.colorize(ISM::Core::Colour::Default::Green)}"

                                #ARCHITECTURE
                                architecturesText = ""
                                greatestVersion.architectures.each_with_index do |architecture, index|
                                    architecturesText += architecture
                                    if index+1 < greatestVersion.architectures.size
                                        architecturesText += " | "
                                    end
                                end
                                if architecturesText.empty?
                                    architecturesText = Default::None
                                end
                                puts    Default::AvailablesArchitecturesField +
                                            "#{architecturesText.colorize(ISM::Core::Colour::Default::Amber)}"

                                #WEBSITE
                                puts    Default::WebsiteField +
                                            "#{greatestVersion.website.colorize(ISM::Core::Colour::Default::Green)}"

                                #AVAILABLE VERSIONS
                                versionsText = ""

                                versionArray = software.versions.sort { |a, b| SemanticVersion.parse(a.version) <=> SemanticVersion.parse(b.version) }

                                versionArray.each_with_index do |version, index|
                                    versionsText += "#{version.version.colorize(ISM::Core::Colour::Default::Green)}"

                                    if index+1 < software.versions.size
                                            versionsText += " | "
                                    end
                                end
                                puts    Default::AvailablesVersionsField +
                                            "#{versionsText}"

                                #INSTALLED VERSIONS
                                installedVersionText = ""

                                versionArray = Ism.installedSoftwares.select { |entry| software.fullName == entry.fullName}.sort { |a, b| SemanticVersion.parse(a.version) <=> SemanticVersion.parse(b.version) }

                                versionArray.each do |installed|

                                    installedVersionText += "#{"\n\t| ".colorize(ISM::Core::Colour::Default::Green)}"

                                    #TO DO
                                    #.colorize(ISM::Core::Colour::Default::SoftRed).back(ISM::Core::Colour::Default::Green).bold
                                    installedVersionText += "#{installed.version.colorize(ISM::Core::Colour::Default::SoftwareVersion)}"

                                    installedVersionText += " { "

                                    if installed.options.empty?
                                        installedVersionText += "#{"#{CommandLine::Default::NoOptionText} ".colorize(ISM::Core::Colour::Default::DarkGray)}"
                                    end

                                    installed.options.each do |option|

                                        if option.active
                                            installedVersionText += "#{option.name.colorize(ISM::Core::Colour::Default::Red)}"
                                        else
                                            installedVersionText += "#{option.name.colorize(ISM::Core::Colour::Default::Blue)}"
                                        end

                                        installedVersionText += " "
                                    end

                                    installedVersionText += "}"

                                end

                                if installedVersionText.empty?
                                    installedVersionText = "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}"
                                end

                                puts    Default::InstalledVersionField +
                                            "#{installedVersionText.colorize(ISM::Core::Colour::Default::Green)}"

                                optionsText = String.new

                                greatestVersion.options.each do |option|

                                    if greatestVersion.uniqueOptions.empty?
                                        optionsText += "\n[#{option.active ? "*".colorize(ISM::Core::Colour::Default::Green) : " "}] #{option.name.colorize(ISM::Core::Colour::Default::Green)}: #{option.description}"
                                    else

                                        greatestVersion.uniqueOptions.each do |uniqueOptionGroup|

                                            if !uniqueOptionGroup.includes?(option.name)
                                                optionsText += "\n[#{option.active ? "*".colorize(ISM::Core::Colour::Default::Green) : " "}] #{option.name.colorize(ISM::Core::Colour::Default::Green)}: #{option.description}"
                                            end

                                        end
                                    end
                                end

                                #UNIQUE DEPENDENCIES
                                uniqueDependenciesSettedText = String.new

                                greatestVersion.uniqueDependencies.each do |uniqueGroup|

                                    uniqueDependenciesSettedText += "\n\t"

                                    uniqueGroup.each_with_index do |dependency, index|

                                        uniqueDependenciesSettedText += "#{dependency.colorize(greatestVersion.uniqueDependencyIsEnabled(dependency) ? ISM::Core::Colour::Default::SoftRed : ISM::Core::Colour::Default::DarkGray)}"

                                        if index+1 < uniqueGroup.size
                                            uniqueDependenciesSettedText += " | "
                                        end

                                    end

                                end

                                puts    Default::UniqueDependenciesField +
                                        (uniqueDependenciesSettedText.empty? ? "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}" : uniqueDependenciesSettedText)

                                #OPTIONS
                                uniqueGroupText = String.new

                                greatestVersion.uniqueOptions.each do |uniqueOptionGroup|

                                    uniqueGroupText += "\n[#{Default::OptionSelectorField.colorize(ISM::Core::Colour::Default::SoftRed)}] ("

                                    uniqueOptionGroup.each_with_index do |uniqueOption, index|
                                        uniqueGroupText += "#{uniqueOption.colorize(ISM::Core::Colour::Default::Green)}"

                                        if index+1 < uniqueOptionGroup.size
                                            uniqueGroupText += " | "
                                        else
                                            uniqueGroupText += ")\n"
                                        end
                                    end

                                    greatestVersion.options.each do |option|

                                        if uniqueOptionGroup.includes?(option.name)
                                            uniqueGroupText += "\t[#{option.active ? "*".colorize(ISM::Core::Colour::Default::Green) : " "}] #{option.name.colorize(ISM::Core::Colour::Default::Green)}: #{option.description}\n"
                                        end

                                    end

                                end

                                if optionsText.empty? && uniqueGroupText.empty?
                                    optionSettedText = "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}"
                                else
                                    optionSettedText = optionsText+uniqueGroupText
                                end

                                puts    Default::OptionsField + optionSettedText

                                #LOCAL PATCHES
                                localPatchesText = String.new

                                Dir[Ism.settings.rootPath+Path::PatchesDirectory+"/#{greatestVersion.versionName}/*"].each do |patch|
                                    patchName = patch.lchop(patch[0..patch.rindex("/")])

                                    localPatchesText += "#{"\n\t| ".colorize(ISM::Core::Colour::Default::Green)}#{patchName.colorize(ISM::Core::Colour::Default::SoftRed)}"
                                end

                                if localPatchesText.empty?
                                    localPatchesText = "#{Default::None.colorize(ISM::Core::Colour::Default::Green)}"
                                end

                                puts    Default::LocalPatchesField + localPatchesText

                                if index < matchingSoftwaresArray.size-1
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
