module ISM

    module Option

        class Software

            class ShowPatches < CommandLine::Option

                module Default

                    ShortText = "-sp"
                    LongText = "showpatches"
                    Description = "Show patch descriptors and installed patch records for one software version"
                    Usage = "Usage: #{CommandLine::Default::Name} software showpatches [softwarename-version]"
                    Unknown = "No software matches %s."
                    None = "No patches."
                    Applied = "Installed patch sequence"
                    Failure = "Cannot read patches for %s. %s"
                    Active = "Selected"
                    Inactive = "Excluded"
                    UnsafeOutput = /[[:cntrl:]]/

                end

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description)
                end

                # Exact versions never fall back to a newer release. A bare name selects the latest.
                def self.resolve(request : String) : ISM::Software::Information
                    name = request.downcase
                    matches = Array(ISM::Software::Information).new

                    Ism.softwares.each do |software|
                        if name == software.name.downcase || name == software.fullName.downcase
                            matches << software.greatestVersion
                        else
                            software.versions.each do |version|
                                if name == version.versionName.downcase || name == version.fullVersionName.downcase
                                    matches << version
                                end
                            end
                        end
                    end

                    if matches.size > 1
                        Core::Notification.ambiguousSearch(matches.map { |entry| entry.fullVersionName })
                        Ism.exitProgram(code: 1)
                    elsif matches.empty?
                        raise ArgumentError.new(Default::Unknown % request.inspect)
                    end

                    return matches.first
                end

                # Example: ism software showpatches @Archivers-Main:Unzip-6.0.0
                def start
                    if ARGV.size != 3
                        puts Default::Description
                        puts Default::Usage

                        if ARGV.size > 3
                            Ism.exitProgram(code: 1)
                        end

                        return
                    end

                    software = ShowPatches.resolve(request: ARGV[2])
                    puts software.colouredFullVersionName
                    entries = PatchInformation.ordered(entries: PatchInformation.entries(software: software))
                    selected = PatchInformation.selectEntries(all: entries, software: software)

                    if entries.empty?
                        puts Default::None
                    end

                    (selected + (entries - selected)).each do |entry|
                        state = selected.includes?(entry) ? Default::Active : Default::Inactive
                        origin = entry.local ? PatchInformation::Default::Local : PatchInformation::Default::Port
                        puts
                        puts "#{state.colorize(Core::Colour::Default::Green)} (#{origin})"
                        entry.descriptor.each_line do |line|
                            puts line.gsub(Default::UnsafeOutput, "")
                        end
                    end

                    installed = Ism.installedSoftwares.find { |entry| entry.fullVersionName == software.fullVersionName }
                    if installed
                        puts
                        puts Default::Applied
                        if installed.appliedPatches.empty?
                            puts Default::None
                        end

                        installed.appliedPatches.each do |record|
                            puts record.toData
                        end
                    end
                rescue exception
                    Core::Notification.error(message: Default::Failure % {ARGV[2]?.inspect, exception.message.to_s.inspect}, error: nil)
                    Ism.exitProgram(code: 1)
                end

            end

        end

    end

end
