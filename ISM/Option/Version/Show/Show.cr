module ISM

    module Option

        class Version

            class Show < CommandLine::Option

                module Default

                    ShortText = "-s"
                    LongText = "show"
                    Description = "Display the current #{CommandLine::Default::Name} version."
                    Usage = "#{CommandLine::Default::Name} version show"
                    Examples = Array(String){"#{CommandLine::Default::Name} version show"}

                end

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                alias View = ISM::Core::Display
                alias Paint = ISM::Core::Colour::Default

                private def revision(arguments : Array(String)) : String?
                    buffer = IO::Memory.new
                    result = Process.run("git", arguments, chdir: "/#{Path::LibraryDirectory}",
                                         output: buffer, error: Process::Redirect::Close)
                    if result.success?
                        buffer.to_s.strip.presence
                    end
                rescue File::Error
                    nil
                end

                def start
                    View.heading(CommandLine::Default::Title)
                    branch = revision(["symbolic-ref", "--short", "-q", "HEAD"])
                    commit = revision(["rev-parse", "--short", "HEAD"])
                    tag = revision(["describe", "--tags", "--exact-match"])
                    View.field("Branch", branch || (commit ? "Detached" : "Unknown"), Paint::Green)
                    if tag
                        View.field("Snapshot", tag, Paint::Amber)
                    end
                    View.field("Revision", commit || "Unknown", Paint::Purple)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
