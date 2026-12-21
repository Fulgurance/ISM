class ISM::Software::Configuration::Parser
    class Assignment < KeyValue
        protected def split(line : String) : Tuple(String, String)?
            if match = /\A\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*\+?)=((?:"[^"$`\\]*"|'[^']*'|[a-zA-Z0-9_.\/:,+%-]*)(?:\s+#[^\n]*)?\s*)\z/.match(line)
                {match[1], match[2]}
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
