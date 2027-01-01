module ISM

    module Option

        class Settings

            class SetRecoveryPath < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                def start
                    unless ARGV.size == 3
                        return showHelp
                    end

                    settings = Ism.hostSettings
                    previous = settings.recoveryPath
                    path = ARGV[2]

                    ISM::Storage::Recovery.validatePath(path: path)

                    if previous != path
                        ISM::Storage::Registry.checkJournal(target: ISM::Storage::Registry.root)
                        settings.recoveryPath = path

                        settings.storeProtections
                    end

                    Core::Interface.setting(label: Default::Label, previous: previous, current: path, forTarget: false, pathValue: true)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
