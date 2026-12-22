module ISM
    module Option
        class Settings
            class Chroot
                class SetMakeOptions
                    module Default
                        Label = "Make options"

                        ShortText = "-smo"
                        LongText = "setmakeoptions"
                        Description = "Set parallel make jobs for the chroot. Use -j followed by the job count."
                        Usage = "#{CommandLine::Default::Name} settings chroot setmakeoptions [-jN]"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings chroot setmakeoptions -j8"}

                    end
                end
            end
        end
    end
end
