module ISM
    module Option
        class Version
            module Default

                ShortText = "-v"
                LongText = "version"
                Description = "Show and manage the ISM version."
                Usage = "#{CommandLine::Default::Name} version [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} version show"}
                Options = [ Option::Version::Show.new,
                            Option::Version::Switch.new]

            end
        end
    end
end
