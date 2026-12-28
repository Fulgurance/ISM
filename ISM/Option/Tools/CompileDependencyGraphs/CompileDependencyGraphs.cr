module ISM
    module Option
        class Tools
            class CompileDependencyGraphs < CommandLine::Option

                def initialize
                    super(Default::ShortText, Default::LongText, Default::Description,
                          usage: Default::Usage, examples: Default::Examples,
                          minimumArguments: 1, multiple: true)
                end

                def start
                    request = ARGV[2]
                    directory = Dir.exists?(request) && (request.includes?('/') || File.file?(File.join(request, Filename::Information)))

                    if directory
                        source = File.expand_path(File.join(request, Filename::Information))
                        portPath = File.dirname(File.dirname(File.dirname(source)))

                        unless ISM::Component.descriptor(portPath, File.basename(portPath), "Port")["TYPE"] == ["Software"]
                            raise ArgumentError.new(Default::Missing)
                        end
                        if !File.file?(source)
                            raise ArgumentError.new(Default::Missing)
                        end

                        root = ISM::Software::Information.loadConfiguration(path: source)

                        if root.port.empty? || root.name.empty? || root.version.empty?
                            raise ArgumentError.new(Default::Missing)
                        end
                        ISM::Software::Versions.read(File.join(File.dirname(File.dirname(source)), ISM::Software::Versions::Default::Filename)).rank(root.version)
                    else
                        root = ISM::Option::Software::ShowPatches.resolve(request: request)
                        source = root.filePath
                    end

                    output = File.expand_path(ARGV[3]? || (directory ? request : Dir.current))

                    if ARGV[3]?.try { |path| path.empty? || (path.ends_with?('/') && !Dir.exists?(output)) }
                        raise ArgumentError.new(ISM::Software::DependencyGraph::Default::InvalidDestination)
                    end
                    if Dir.exists?(output)
                        output = File.join(output, ISM::Software::DependencyGraph::Default::Filename)
                    end

                    graph = ISM::Software::DependencyGraph.new
                    Core::Display.heading(text: Default::Heading)
                    Core::Notification::CatalogueDisplay.title(software: root)
                    Ism.startCalculationAnimation(title: ISM::Software::DependencyGraph::Default::Progress)
                    begin
                        graph.generate(root: root, source: source, destination: output)
                    ensure
                        Ism.cleanCalculationAnimation
                        puts
                    end
                    Core::Display.field(label: Default::Output, value: output, colour: Core::Colour::Default::Purple)
                    Core::Interface.field(label: Default::Size, value: Default::Bytes % File.size(filename: output))
                    Core::Interface.field(label: Default::Versions, value: graph.versions)
                    Core::Interface.field(label: Default::Branches, value: graph.branches)
                    Core::Interface.field(label: Core::Interface::Default::Status, value: Default::Saved, colour: Core::Colour::Default::Green)
                rescue exception
                    Core::Notification.error(message: Default::Failure % exception.message.to_s.inspect, error: nil)
                    Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
                end
            end
        end
    end
end
