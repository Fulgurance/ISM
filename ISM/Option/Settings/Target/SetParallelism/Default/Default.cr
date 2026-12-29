module ISM

    module Option

        class Settings

            class Target

                class SetParallelism

                    module Default

                        Label = "Parallelism"

                        ShortText = "-spa"
                        LongText = "setparallelism"
                        Description = "Choose automatic, physical or logical CPU scheduling."
                        Usage = "#{CommandLine::Default::Name} settings target setparallelism automatic|physical|logical"
                        Examples = Array(String){"#{CommandLine::Default::Name} settings target setparallelism physical"}

                    end
                end
            end
        end
    end
end
