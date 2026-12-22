module ISM
    module Option
        class Port
            module Default

                ShortText = "-p"
                LongText = "port"
                Description = "Manage ISM ports."
                Usage = "#{CommandLine::Default::Name} port [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} port search Web"}
                Options = [ Option::Port::Open.new,
                            Option::Port::Close.new,
                            Option::Port::Synchronize.new,
                            Option::Port::Search.new]

            end
        end
    end
end
