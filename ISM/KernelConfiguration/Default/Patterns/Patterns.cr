module ISM
    module KernelConfiguration
        module Default
            module Patterns

                RecipeKernelRequirement = /\ACONFIG_[A-Za-z0-9_]+(?:[ \t]*=[ \t]*(?:[ymn]|-?[0-9]+|0[xX][0-9a-fA-F]+|"(?:[^"\\\x00\r\n]|\\["\\])*"))?\z/
                Number = /\A(?:-?[0-9]+|0[xX][0-9a-fA-F]+)\z/
                IntegerValue = /\A-?[0-9]+\z/
                HexadecimalValue = /\A(?:0[xX])?[0-9a-fA-F]+\z/
                ConfigHexadecimalValue = /\A0[xX][0-9a-fA-F]+\z/
                InvalidString = /[\x00\r\n]/
                ConfigValue = /\ACONFIG_([A-Za-z0-9_]+)=(.*)\z/

            end
        end
    end
end
