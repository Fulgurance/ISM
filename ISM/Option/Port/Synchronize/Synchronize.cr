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
                    SynchronizationTitle = "Port synchronization: "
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
                    puts
                    progress = Core::PortProgress.new(ports.size, ports.count(&.local?))

                    begin
                        previousCheckouts = checkedOutPorts(ports, progress, Core::PortProgress::Default::Checking)
                        synchronizedPorts = Ism.synchronizePorts(progress)
                        currentCheckouts = checkedOutPorts(ports, progress, Core::PortProgress::Default::Results)
                        softwareCount = 0

                        ports.each_with_index do |port, index|
                            progress.scan(Core::PortProgress::Default::Catalogue, port.displayName, index)
                            if currentCheckouts.has_key?(port.name)
                                softwareCount += port.availableSoftwareCount { |name| progress.software(name) }
                            end
                        end
                    ensure
                        progress.finish
                    end

                    showSummary(
                        ports: ports,
                        softwareCount: softwareCount,
                        previousCheckouts: previousCheckouts,
                        currentCheckouts: currentCheckouts,
                        synchronizedPorts: synchronizedPorts
                    )
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Records the registered ports with usable Git checkouts.
                # Example: a temporarily empty port folder is left out.
                private def checkedOutPorts(ports : Array(ISM::Port), progress : Core::PortProgress, phase : String) : Hash(String, ISM::Port)
                    checkouts = Hash(String, ISM::Port).new

                    ports.each_with_index do |port, index|
                        progress.scan(phase, port.displayName, index)
                        if port.checkedOut?
                            checkouts[port.name] = port
                        end
                    end

                    return checkouts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Prints counts from checkout snapshots and this run's Git results.
                # Example: three registrations and one failed pull reports two synchronized ports.
                private def showSummary(ports : Array(ISM::Port),
                                        softwareCount : Int32,
                                        previousCheckouts : Hash(String, ISM::Port),
                                        currentCheckouts : Hash(String, ISM::Port),
                                        synchronizedPorts : Array(String))
                    successful = synchronizedPorts.to_set
                    localCount = ports.count { |port| port.local? }
                    remoteCount = ports.size - localCount
                    failed = ports.reject { |port| successful.includes?(port.name) }
                    addedCount = currentCheckouts.keys.count { |name| !previousCheckouts.has_key?(name) }
                    removedCount = previousCheckouts.keys.count { |name| !currentCheckouts.has_key?(name) }

                    showSynchronizationResult(failed: failed)

                    puts
                    showCount(Default::NewPortsText, addedCount, Core::Colour::Default::Green)
                    showCount(Default::DeletedPortsText, removedCount, removedCount.zero? ? Core::Colour::Default::DarkGray : Core::Colour::Default::Amber)
                    showCount(Default::OpenedPortsText, ports.size, Core::Colour::Default::Purple)
                    showCount(Default::LocalPortsText, localCount, Core::Colour::Default::Purple)
                    showCount(Default::RemotePortsText, remoteCount, Core::Colour::Default::Purple)
                    showCount(Default::TotalSynchronizedPortsText, successful.size, Core::Colour::Default::Green)
                    showCount(Default::FailedPortsText, failed.size, failed.empty? ? Core::Colour::Default::DarkGray : Core::Colour::Default::Red)
                    softwareNoun = Core::Notification.softwareCountNoun(count: softwareCount)
                    showCount(Default::TotalAvailableSoftwaresText % {softwareNoun}, softwareCount, Core::Colour::Default::Green)

                    if !failed.empty?
                        Ism.exitProgram(code: ISM::Core::ExitCode::SynchronizationFailure)
                    end

                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def showCount(label : String, count : Int32, colour : Core::Colour::Value)
                    puts "#{label.colorize(Core::Colour::Default::White)} #{count.colorize(colour)}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Prints the final status before any per-port diagnostic.
                # Example: Failed! is followed by an empty line and the reasons in registration order.
                private def showSynchronizationResult(failed : Array(ISM::Port))
                    if failed.empty?
                        Core::Notification.calculationResult(title: Default::SynchronizationTitle, text: Default::SynchronizationDoneText, success: true, fitToTerminal: false)
                        puts
                        puts Default::SynchronizedText.colorize(ISM::Core::Colour::Default::Green).to_s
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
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
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Colours Git's access advice across both lines when it wraps the sentence.
                # Example: "Please make sure you have the correct access rights" starts the orange text.
                private def colourGitAccessAdvice(text : String) : String
                    return text.gsub(Default::GitAccessAdvicePattern) do |advice|
                        advice.colorize(ISM::Core::Colour::Default::Amber).to_s
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
