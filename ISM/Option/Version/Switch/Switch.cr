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

                        process = Process.run(  "git describe --all",
                                                output: processResult,
                                                shell: true,
                                                chdir: "/#{Path::LibraryDirectory}")
                        previousVersion = processResult.to_s.strip
                        previousVersion = previousVersion.lchop(previousVersion[0..previousVersion.rindex("/")])

                        Core::Display.heading(text: Default::Heading)
                        Core::Display.field(label: Default::Previous, value: previousVersion, colour: Core::Colour::Default::DarkGray)
                        Core::Display.field(label: Default::Requested, value: currentVersion, colour: Core::Colour::Default::Green)
                        puts
                        process = Process.run(  "git switch --detach #{currentVersion}",
                                                shell: true,
                                                chdir: "/#{Path::LibraryDirectory}")

                        if !process.success?
                            process = Process.run(  "git switch #{currentVersion}",
                                                    shell: true,
                                                    chdir: "/#{Path::LibraryDirectory}")
                        end

                        showStep(label: Default::Switch, success: process.success?)
                        process = Process.run(  "CRYSTAL_WORKERS=#{Ism.settings.makeOptions[2..-1]} crystal build --release Main.cr -o #{"#{Ism.settings.rootPath}#{Path::BinaryDirectory}#{Filename::IsmBinary}"}",
                                                shell: true,
                                                chdir: "/#{Path::LibraryDirectory}")

                        showStep(label: Default::Rebuild, success: process.success?)
                        process = Process.run(  "git update-ref -d /refs/heads/#{previousVersion}",
                                                shell: true,
                                                chdir: "/#{Path::LibraryDirectory}")
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
