module ISM
    module Core
        class Data
            module Default

                Indentation = "    "
                Section = /\A[A-Z][A-Z0-9_]*\z/
                InvalidData = "%s:%d: %s"
                ControlCharacter = /[[:cntrl:]]/
                Entry = "ENTRY"
                Key = "KEY"
                Value = "VALUE"

            end
        end
    end
end
