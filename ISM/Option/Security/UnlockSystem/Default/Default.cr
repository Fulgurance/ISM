module ISM
    module Option
        class Security
            class UnlockSystem
                module Default

                    ShortText = "-u"
                    LongText = "unlocksystem"
                    Description = "Unlock access to protected library and executable directories."
                    Usage = "#{CommandLine::Default::Name} security unlocksystem"
                    Examples = Array(String){"#{CommandLine::Default::Name} security unlocksystem"}
                    SetText = "Unlocking access to the system"

                end
            end
        end
    end
end
