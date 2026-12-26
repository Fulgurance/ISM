module ISM
    module Option
        class Component
            class Show < CommandLine::Option
                def initialize(@parent : CommandLine::Option? = nil, @subject = String.new,
                               @selected : CommandLine::Option? = nil, @invalid = false)
                    super(shortText: Component::Default::ShowShort, longText: Component::Default::Show, description: Component::Default::ShowDescription,
                                usage: Component::Default::ShowUsage, examples: [Component::Default::ListExample, Component::Default::SearchExample, Component::Default::EnableExample],
                                subjectFirst: true, optionalSubject: true)
                end

                def contextual?
                    !@parent.nil?
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def showContext(root)
                    parent = @parent

                    unless parent
                        return
                    end

                    catalogue = File.join(root, Path::SoftwaresDirectory)
                    registry = ISM::Component::Registry.new

                    if Dir.exists?(catalogue)
                        Dir.each_child(catalogue) do |port|
                            if port.starts_with?(ISM::Port::Default::OpeningDirectoryPrefix)
                                next
                            end

                            folder = File.join(catalogue, port)
                            kind = ISM::Component.descriptor(root: folder, expected: port, kind: Component::Default::PortKind)

                            if kind[Component::Default::TypeField] == [Component::Default::Kind]
                                registry.scan(root: folder, port: port)
                            end
                        end
                    end

                    allowed = registry.componentActions(subject: @subject)

                    if allowed
                        parent.showSubjectHelp(subject: @subject, selected: @selected, allowed: allowed)
                    else
                        parent.showHelp
                    end

                    if @invalid
                        Ism.exitProgram(code: Core::ExitCode::InvalidArgument)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def start
                    if ARGV.size == 2
                        Ism.registry.display(kind: Component::Default::Kind)
                    else
                        Ism.registry.display(kind: Component::Default::Kind, query: ARGV[1])
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
