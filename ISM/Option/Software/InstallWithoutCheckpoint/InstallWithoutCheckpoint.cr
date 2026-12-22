module ISM
    module Option
        class Software
            class InstallWithoutCheckpoint < Install

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples)
                end

                def start
                    install(temporary: false, withoutCheckpoint: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
