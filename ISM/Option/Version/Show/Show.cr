module ISM

    module Option

        class Version

            class Show < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                alias View = ISM::Core::Display
                alias Paint = ISM::Core::Colour::Default

                def start
                    metadata, fingerprint = Default::Identity
                    branch, revision, tag, status = metadata

                    View.heading(text: CommandLine::Default::Title)

                    unless revision.empty?
                        if branch == Default::Head
                            View.field(label: Default::Branch, value: Default::Detached, colour: Paint::Amber)
                        elsif !branch.empty?
                            View.field(label: Default::Branch, value: branch, colour: Paint::Green)
                        end

                        unless tag.empty?
                            View.field(label: Default::Snapshot, value: tag, colour: Paint::Amber)
                        end

                        View.field(label: Default::Revision, value: revision, colour: Paint::Purple)

                        unless status.zero?
                            state = status.positive? ? Default::Modified : Default::Unverified

                            View.field(label: Default::Checkout, value: state, colour: Paint::Amber)
                        end
                    end

                    View.field(label: Default::Source, value: fingerprint[0, Default::Length], colour: Paint::Green)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
