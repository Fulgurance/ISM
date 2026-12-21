module ISM

    module Option

        class Software

            class ShowPatches < CommandLine::Option

                module Default

                    ShortText = "-sp"
                    LongText = "showpatches"
                    Description = "Show patch details and installation records. A name alone selects the latest available version."
                    Usage = "#{CommandLine::Default::Name} software showpatches [softwarename]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software showpatches Python",
                        "#{CommandLine::Default::Name} software showpatches Python-3.13.0"
                    }
                    Unknown = "No software matches %s."
                    Failure = "Cannot read patches for %s. %s"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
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
                        Ism.exitProgram(code: ISM::Core::ExitCode::AmbiguousSoftwareName)
                    elsif matches.empty?
                        raise ArgumentError.new(Default::Unknown % request.inspect)
                    end

                    return matches.first
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Example: ism software showpatches @Archivers-Main:Unzip-6.0.0
                def start
                    if ARGV.size != 3
                        showHelp

                        if ARGV.size > 3
                            Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                        end

                        return
                    end

                    software = ShowPatches.resolve(request: ARGV[2])
                    installed = Ism.installedSoftwares.find { |entry| entry.fullVersionName == software.fullVersionName }
                    verified = Core::Notification.showPatches(software: software, installed: installed)

                    if !verified
                        Ism.exitProgram(code: ISM::Core::ExitCode::PatchVerificationFailure)
                    end
                rescue exception
                    Core::Notification.error(message: Default::Failure % {ARGV[2]?.inspect, exception.message.to_s.inspect}, error: nil)
                    Ism.exitProgram(code: ISM::Core::ExitCode::PatchOperationFailure)
                end

            end

        end

    end

end
