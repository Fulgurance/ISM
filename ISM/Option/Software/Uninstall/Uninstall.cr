module ISM

    module Option

        class Software

            class Uninstall < CommandLine::Option

                module Default

                    ShortText = "-ui"
                    LongText = "uninstall"
                    Description = "Uninstall specific(s) software(s)"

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
                        userRequest = ARGV[2..-1].uniq
                        Ism.requestedSoftwares = Ism.getRequestedSoftwares(userRequest, allowSearchByNameOnly: true)

                        #No match found
                        if userRequest.size != Ism.requestedSoftwares.size
                            wrongArguments = Array(String).new

                            userRequest.each do |request|
                                exist = false

                                Ism.requestedSoftwares.each do |software|
                                    if request.downcase == software.fullName.downcase || request.downcase == software.fullVersionName.downcase
                                        exist = true
                                        break
                                    end
                                end

                                if !exist
                                    wrongArguments.push(request)
                                end
                            end

                            ISM::Core::Notification.noMatchFound(wrongArguments)
                            Ism.exitProgram
                        end

                        #No available version found
                        if Ism.requestedSoftwares.any? {|software| software.version == ""}
                            wrongArguments = Array(String).new

                            Ism.requestedSoftwares.each do |software|
                                if software.version == ""
                                    wrongArguments.push(software.versionName)
                                end
                            end

                            ISM::Core::Notification.noVersionAvailable(wrongArguments)
                            Ism.exitProgram
                        end

                        #Software not installed yet
                        if Ism.requestedSoftwares.any? {|software| !Ism.softwareIsInstalled(software)}
                            wrongArguments = Array(String).new

                            Ism.requestedSoftwares.each do |software|
                                if !Ism.softwareIsInstalled(software)
                                    wrongArguments.push(software.name)
                                end
                            end

                            ISM::Core::Notification.softwareNotInstalled(wrongArguments)
                            Ism.exitProgram
                        end

                        ISM::Core::Notification.calculationTitle

                        unneededSoftwares = Ism.getUnneededSoftwares

                        Ism.cleanCalculationAnimation
                        ISM::Core::Notification.calculationDone
                        ISM::Core::Notification.softwareList(unneededSoftwares, :uninstallation) do |software|
                            Ism.getSoftwareStatus(software: software)
                        end
                        ISM::Core::Notification.uninstallationQuestion(unneededSoftwares.size)

                        userAgreement = Ism.getUserAgreement

                        if userAgreement
                            Ism.uninstallSoftwares(unneededSoftwares)
                        end
                    end
                end

            end

        end

    end

end
