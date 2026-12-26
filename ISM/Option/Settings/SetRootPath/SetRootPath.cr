module ISM
    module Option
        class Settings
            class SetRootPath < CommandLine::Option

                def initialize
                    super(  Default::ShortText,
                            Default::LongText,
                            Default::Description,
                            usage: Default::Usage,
                            examples: Default::Examples,
                            minimumArguments: 1)
                end

                def start
                    if ARGV.size == 2 || ARGV[2].empty?
                        showHelp
                    else
                        path = ARGV[2]

                        if path[-1] != '/'
                            path = "#{path}/"
                        end

                        previous = Ism.settings.rootPath
                        active = ISM::Storage::Registry.register(target: path, configuring: true)

                        if active.nil?
                            return
                        end

                        Ism.settings.setRootPath(rootPath: path, initialise: active)
                        Core::Interface.setting(label: Default::Label, previous: previous, current: Ism.settings.rootPath, chroot: false)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
