module ISM

    module Option

        class Port

            class Synchronize < CommandLine::Option

                module Default

                    ShortText = "-sy"
                    LongText = "synchronize"
                    Description = "Synchronize the port database"
                    SynchronizationTitle = "#{CommandLine::Default::Name.capitalize} start to synchronizing: "
                    SynchronizationDoneText = "Done !"
                    SynchronizedText = "The database is synchronized"
                    SynchronizationFailedText = "Some ports could not be synchronized"
                    NewPortsText = "New port checkouts:"
                    DeletedPortsText = "Removed port checkouts:"
                    OpenedPortsText = "Opened ports:"
                    TotalSynchronizedPortsText = "Synchronized ports:"
                    FailedPortsText = "Failed ports:"
                    TotalAvailableSoftwaresText = "Available software:"

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description)
                end

                # Compares checkout state before and after the Git commands finish.
                # Example: a registered port only counts as new after checkout succeeds.
                def start
                    ports = Ism.ports.uniq { |port| port.name }
                    previousCheckouts = checkedOutPorts(ports: ports)

                    Ism.startCalculationAnimation(title: Default::SynchronizationTitle, text: CommandLine::Default::SynchronizationWaitingText)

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
                    failed = ports.reject { |port| successful.includes?(port.name) }
                    addedCount = currentCheckouts.keys.count { |name| !previousCheckouts.has_key?(name) }
                    removedCount = previousCheckouts.keys.count { |name| !currentCheckouts.has_key?(name) }
                    softwareCount = currentCheckouts.values.sum { |port| port.availableSoftwareCount }

                    if failed.empty?
                        print "#{Default::SynchronizationDoneText.colorize(ISM::Core::Colour::Default::Green)}
"
                        puts Default::SynchronizedText.colorize(ISM::Core::Colour::Default::Green)
                    else
                        puts Default::SynchronizationFailedText.colorize(ISM::Core::Colour::Default::Red)
                    end

                    puts
                    puts "#{Default::NewPortsText.colorize(ISM::Core::Colour::Default::Green)} #{addedCount}"
                    puts "#{Default::DeletedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{removedCount}"
                    puts "#{Default::OpenedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{ports.size}"
                    puts "#{Default::TotalSynchronizedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{successful.size}"
                    puts "#{Default::FailedPortsText.colorize(ISM::Core::Colour::Default::Green)} #{failed.size}"
                    puts "#{Default::TotalAvailableSoftwaresText.colorize(ISM::Core::Colour::Default::Green)} #{softwareCount}"

                    if !failed.empty?
                        puts failed.map { |port| "@#{port.name}" }.join(", ")
                    end
                end

            end

        end

    end

end
