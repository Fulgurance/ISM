class ISM::Software::Configuration::Parser
    class KeyValue < Parser
        protected def split(line : String) : Tuple(String, String)?
            if match = /\A\s*([A-Za-z0-9_.-]+)\s*=\s*(.*)\z/.match(line)
                {match[1], match[2]}
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
