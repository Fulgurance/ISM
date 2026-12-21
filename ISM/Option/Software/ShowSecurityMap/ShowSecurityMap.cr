module ISM

    module Option

        class Software

            class ShowSecurityMap < CommandLine::Option

                module Default

                    ShortText = "-ssm"
                    LongText = "showsecuritymap"
                    Description = "Display the security map for a software name or version."
                    Usage = "#{CommandLine::Default::Name} software [softwarename] showsecuritymap"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} software Python showsecuritymap",
                        "#{CommandLine::Default::Name} software Python-3.13.0 showsecuritymap"
                    }
                    UnknownSoftware = "No software matches %s."
                    MissingMap = "No security map is available for %s."
                    ReadFailure = "Could not display the security map for %s. %s"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1,
                            subjectFirst: true)
                end

                # Read the declared rules without applying permissions to the target.
                # Example: ism software SystemBase showsecuritymap
                def start
                    if ARGV.size != 3
                        showHelp

                        if ARGV.size > 3
                            Ism.exitProgram(code: ISM::Core::ExitCode::InvalidArgument)
                        end

                        return
                    end

                    showMap(request: ARGV[1])
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def showMap(request : String)
                    software = findSoftware(request: request)

                    if !software
                        Core::Notification.error(message: Default::UnknownSoftware % request.inspect, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::SoftwareNotFound)
                    end

                    path = software.securityMapFilePath

                    if !File.file?(path)
                        Core::Notification.error(message: Default::MissingMap % software.fullVersionName, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::SecurityMapFailure)
                    end

                    map = ISM::Software::SecurityMap.readData(path)
                    Core::Notification.securityMap(software: software, map: map)

                    rescue exception
                        message = Default::ReadFailure % {request.inspect, exception.message.to_s.inspect}
                        Core::Notification.error(message: message, error: nil)
                        Ism.exitProgram(code: ISM::Core::ExitCode::SecurityMapFailure)
                end

                # Match complete names only. An unknown version must never select another map.
                # Example: @SystemBase-Main:SystemBase-0.2.0 selects that exact version.
                private def findSoftware(request : String) : ISM::Software::Information?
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
                    end

                    return matches.first?
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
