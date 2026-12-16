module ISM

    module Option

        class Port

            class Synchronize < CommandLine::Option

                module Default

                    ShortText = "-sy"
                    LongText = "synchronize"
                    Description = "Refresh the software catalogue from remote ports and local directories."
                    Usage = "#{CommandLine::Default::Name} port synchronize"
                    Examples = Array(String){"#{CommandLine::Default::Name} port synchronize"}
                    SynchronizationTitle = "#{CommandLine::Default::Name.capitalize} start to synchronizing: "
                    SynchronizationDoneText = "Done!"
                    SynchronizedText = "The database is synchronized"
                    SynchronizationFailedText = "Failed!"
                    PortFailureReasonText = "%s\nReason: %s"
                    LocalPortFailureReasonText = "%s from %s\nReason: %s"
                    GitAccessAdvicePattern = /Please make sure you have the correct access rights(?:\r?\n| )and the repository exists\./
                    UnknownSynchronizationFailureText = "No further details were reported."
                    NewPortsText = "New port checkouts:"
                    DeletedPortsText = "Removed port checkouts:"
                    OpenedPortsText = "Opened ports:"
                    LocalPortsText = "Local ports:"
                    RemotePortsText = "Remote ports:"
                    TotalSynchronizedPortsText = "Synchronized ports:"
                    FailedPortsText = "Failed ports:"
                    TotalAvailableSoftwaresText = "Available %s:"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                # Compares checkout state before and after the Git commands finish.
                # Example: a registered port only counts as new after checkout succeeds.
                def start
                    ports = Ism.ports.uniq { |port| port.name }
                    previousCheckouts = checkedOutPorts(ports: ports)

                    if ISM::Core::Terminal.supportsAnimation
                        Ism.startCalculationAnimation(title: Default::SynchronizationTitle, text: CommandLine::Default::SynchronizationWaitingText)
                    end

                    synchronizedPorts = Ism.synchronizePorts
                    currentCheckouts = checkedOutPorts(ports: ports)

                    showSummary(
                        ports: ports,
                        previousCheckouts: previousCheckouts,
                        currentCheckouts: currentCheckouts,
                        synchronizedPorts: synchronizedPorts
                    )
                end

                # Records the registered ports with usable Git checkouts.
                # Example: a temporarily empty port folder is left out.
                private def checkedOutPorts(ports : Array(ISM::Port)) : Hash(String, ISM::Port)
                    checkouts = Hash(String, ISM::Port).new

                    ports.each do |port|
                        if port.checkedOut?
                            checkouts[port.name] = port
                        end
                    end

                    return checkouts
                end

                # Prints counts from checkout snapshots and this run's Git results.
                # Example: three registrations and one failed pull reports two synchronized ports.
                private def showSummary(ports : Array(ISM::Port),
                                        previousCheckouts : Hash(String, ISM::Port),
                                        currentCheckouts : Hash(String, ISM::Port),
                                        synchronizedPorts : Array(String))
                    successful = synchronizedPorts.to_set
                    localCount = ports.count { |port| port.local? }
                    remoteCount = ports.size - localCount
                    failed = ports.reject { |port| successful.includes?(port.name) }
                    addedCount = currentCheckouts.keys.count { |name| !previousCheckouts.has_key?(name) }
                    removedCount = previousCheckouts.keys.count { |name| !currentCheckouts.has_key?(name) }
                    softwareCount = currentCheckouts.values.sum { |port| port.availableSoftwareCount }

                    showSynchronizationResult(failed: failed)

                    puts
                    puts "#{Default::NewPortsText.colorize(ISM::Core::Colour::Default::Green)} #{addedCount}"
                    puts "#{Default::DeletedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{removedCount}"
                    puts "#{Default::OpenedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{ports.size}"
                    puts "#{Default::LocalPortsText.colorize(ISM::Core::Colour::Default::Green)} #{localCount}"
                    puts "#{Default::RemotePortsText.colorize(ISM::Core::Colour::Default::Green)} #{remoteCount}"
                    puts "#{Default::TotalSynchronizedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{successful.size}"
                    puts "#{Default::FailedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{failed.size}"
                    softwareNoun = ISM::Core::Notification.softwareCountNoun(count: softwareCount)
                    availableSoftwareLabel = Default::TotalAvailableSoftwaresText % {softwareNoun}
                    puts "#{availableSoftwareLabel.colorize(ISM::Core::Colour::Default::Green)} #{softwareCount}"

                    if !failed.empty?
                        Ism.exitProgram(code: ISM::Core::ExitCode::SynchronizationFailure)
                    end

                end

                # Prints the final status before any per-port diagnostic.
                # Example: Failed! is followed by an empty line and the reasons in registration order.
                private def showSynchronizationResult(failed : Array(ISM::Port))
                    if failed.empty?
                        Core::Notification.calculationResult(title: Default::SynchronizationTitle, text: Default::SynchronizationDoneText, success: true, fitToTerminal: false)
                        puts
                        puts Default::SynchronizedText.colorize(ISM::Core::Colour::Default::Green)
                    else
                        Core::Notification.calculationResult(title: Default::SynchronizationTitle, text: Default::SynchronizationFailedText, success: false, fitToTerminal: false)
                        puts

                        failed.each_with_index do |port, index|
                            if index > 0
                                Core::Notification.separator
                            end

                            showPortFailure(port: port)
                        end
                    end
                end

                # Shows the stored error next to its port and, for local ports, the full path.
                # Example: a missing local source remains identifiable even when other ports succeeded.
                private def showPortFailure(port : ISM::Port)
                    name = port.colouredDisplayName
                    reason = port.synchronizationFailure || Default::UnknownSynchronizationFailureText

                    if port.local?
                        message = Default::LocalPortFailureReasonText % {name, port.colouredLocalPath, reason}
                    else
                        message = Default::PortFailureReasonText % {name, reason}
                    end

                    puts Core::Notification.colourReasonLabels(text: colourGitAccessAdvice(text: message))
                end

                # Colours Git's access advice across both lines when it wraps the sentence.
                # Example: "Please make sure you have the correct access rights" starts the orange text.
                private def colourGitAccessAdvice(text : String) : String
                    return text.gsub(Default::GitAccessAdvicePattern) do |advice|
                        advice.colorize(ISM::Core::Colour::Default::Amber).to_s
                    end
                end

            end

        end

    end

end
