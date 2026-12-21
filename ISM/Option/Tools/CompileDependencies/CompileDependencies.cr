module ISM
    module Option
        class Tools

            class CompileDependencies < CommandLine::Option

                module Default

                    ShortText = "-cd"
                    LongText = "compiledependencies"
                    Description = "Generate an optional dependency graph for a software version or local recipe directory. The optional output is an existing directory or a file path. By default, use the current directory for a name or the recipe directory for a local path."
                    Usage = "#{CommandLine::Default::Name} tools compiledependencies [software or directory] [optional output]"
                    Examples = Array(String){
                        "#{CommandLine::Default::Name} tools compiledependencies Gcc",
                        "#{CommandLine::Default::Name} tools compiledependencies @ProgrammingTools-Main:Gcc-15.2.0 /tmp",
                        "#{CommandLine::Default::Name} tools compiledependencies ./Gcc/15.2.0 ./DependencyGraph.inf"
                    }
                    Generating = "Generating precompiled dependencies for %s"
                    Complete = "Precompiled dependencies generated successfully"
                    Summary = "File: %s (%d bytes)\n    Software versions analysed: %d\n    Dependency branches generated: %d"
                    Failure = "Cannot generate precompiled dependencies. %s"
                    Missing = "Expected a local software directory containing Information.inf."

                end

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
                        SemanticVersion.parse(root.version)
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
                    Core::Notification.runningProcess(message: Default::Generating % root.colouredFullVersionName)
                    Ism.startCalculationAnimation(title: ISM::Software::DependencyGraph::Default::Progress)
                    begin
                        graph.generate(root: root, source: source, destination: output)
                    ensure
                        Ism.cleanCalculationAnimation
                        puts
                    end
                    Core::Notification.runningProcess(message: Default::Complete)
                    Core::Notification.runningSubProcess(message: Default::Summary % {output.inspect, File.size(output), graph.versions, graph.branches})
                rescue exception
                    Core::Notification.error(message: Default::Failure % exception.message.to_s.inspect, error: nil)
                    Ism.exitProgram(code: Core::ExitCode::ExecutionFailure)
                end
            end
        end
    end
end
