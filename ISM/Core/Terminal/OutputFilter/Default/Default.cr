module ISM
    module Core
        module Terminal
            class OutputFilter
                module Default

                    StyleLimit = 96
                    Reset = "\e[0m"
                    SequenceStart = "\e["
                    Style = /\A(?:(?:0|1|3|4|22|23|24|[34][0-7]|39|49|9[0-7]|10[0-7]|[34]8;(?:5;\d{1,3}|2;\d{1,3};\d{1,3};\d{1,3}))(?:;|\z))*\z/

                end
            end
        end
    end
end
