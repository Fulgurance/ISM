module ISM
    class KernelOptionCatalog
        module Default
            module Patterns

                Comment = /"(?:\\.|[^"\\])*"|#.*$/
                SymbolDefinition = /\A(?:#{Default::KconfigKeywords[:config]}|#{Default::KconfigKeywords[:menuconfig]})\s+([A-Za-z0-9_]+)\z/
                Type = /\A(#{Default::KconfigKeywords[:bool]}|#{Default::KconfigKeywords[:tristate]}|#{Default::KconfigKeywords[:defBool]}|#{Default::KconfigKeywords[:defTristate]}|#{Default::KconfigKeywords[:string]}|#{Default::KconfigKeywords[:hex]}|#{Default::KconfigKeywords[:int]})(?:\s+(.*))?\z/
                Prompt = /\A"((?:\\.|[^"\\])*)"(?:\s+#{Default::KconfigKeywords[:if]}\s+(.+))?\z/
                Source = /\A#{Default::KconfigKeywords[:source]}\s+"([^"]+)"\z/

            end
        end
    end
end
