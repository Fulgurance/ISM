module ISM
    module Core
        module Terminal
            class OutputFilter
                module Default
                    enum State : UInt8
                        Text
                        Escape
                        Control
                        Title
                        Terminator
                    end
                end
            end
        end
    end
end
