module ISM

    module Option

        class Port < CommandLine::Option

            module Default

                ShortText = "-p"
                LongText = "port"
                Description = "Manage #{CommandLine::Default::Name} ports."
                Usage = "#{CommandLine::Default::Name} port [command]"
                Examples = Array(String){"#{CommandLine::Default::Name} port search Web"}
                Options = [ Option::Port::Open.new,
                            Option::Port::Close.new,
                            Option::Port::Synchronize.new,
                            Option::Port::Search.new]

            end

            def initialize
                super(  Default::ShortText,
                        Default::LongText,
                        Default::Description,
                        Default::Options,
                        usage: Default::Usage,
                        examples: Default::Examples)
            end

        end

    end

end
