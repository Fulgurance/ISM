module ISM
    module Option
        class Security
            class LockSystem
                module Default

                    ShortText = "-l"
                    LongText = "locksystem"
                    Description = "Lock access to protected library and executable directories."
                    Usage = "#{CommandLine::Default::Name} security locksystem"
                    Examples = Array(String){"#{CommandLine::Default::Name} security locksystem"}
                    SetText = "Locking access to the system"

                end
            end
        end
    end
end
