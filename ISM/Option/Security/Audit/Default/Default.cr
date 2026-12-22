module ISM
    module Option
        class Security
            class Audit
                module Default

                    ShortText = "-a"
                    LongText = "audit"
                    Description = "Check installed software against the available security advisories."
                    Usage = "#{CommandLine::Default::Name} security audit"
                    Examples = Array(String){"#{CommandLine::Default::Name} security audit"}

                end
            end
        end
    end
end
