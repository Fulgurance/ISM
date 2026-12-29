module ISM

    module Option

        class Version

            class Switch < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                private def showStep(*, label, success)
                    if success
                        Core::Interface.field(label: label, value: Core::Interface::Default::Done, colour: Core::Colour::Default::Green)
                    else
                        Core::Interface.field(label: label, value: Core::Interface::Default::Failed, colour: Core::Colour::Default::SoftRed)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def start
                    if ARGV.size == 2
                        showHelp
                    else
                        currentVersion = ARGV[2]

                        processResult = IO::Memory.new

                        process = ISM::Log.run(command: "/usr/bin/git", args: ["describe", "--all"],
                                                output: processResult,
                                                shell: false,
                                                chdir: "/#{Path::LibraryDirectory}")
                        previousVersion = processResult.to_s.strip
                        unless process.success?
                            raise IO::Error.new(Default::Revision)
                        end

                        previousVersion = previousVersion.lchop("heads/").lchop("tags/").lchop("remotes/")

                        Core::Display.heading(text: Default::Heading)
                        Core::Display.field(label: Default::Previous, value: previousVersion, colour: Core::Colour::Default::DarkGray)
                        Core::Display.field(label: Default::Requested, value: currentVersion, colour: Core::Colour::Default::Green)
                        puts
                        process = ISM::Log.run(command: "/usr/bin/git", args: ["switch", "--detach", "--", currentVersion],
                                                shell: false,
                                                chdir: "/#{Path::LibraryDirectory}")

                        if !process.success?
                            process = ISM::Log.run(command: "/usr/bin/git", args: ["switch", "--", currentVersion],
                                                    shell: false,
                                                    chdir: "/#{Path::LibraryDirectory}")
                        end

                        showStep(label: Default::Switch, success: process.success?)
                        unless process.success?
                            raise IO::Error.new(Default::Switch)
                        end

                        process = ISM::Log.run(command: "/usr/bin/crystal", args: ["build", "--release", "Main.cr", "-o", File.join(Ism.hostSettings.targetPath, Path::BinaryDirectory, Filename::IsmBinary)], env: {"CRYSTAL_WORKERS" => Core::Parallelism.resolve(settings: Ism.hostSettings)},
                                                shell: false,
                                                chdir: "/#{Path::LibraryDirectory}")

                        showStep(label: Default::Rebuild, success: process.success?)

                        unless process.success?
                            raise IO::Error.new(Default::Rebuild)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
