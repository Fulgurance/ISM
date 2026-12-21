class ISM::Software::Configuration::Parser
    class Directive < Parser
        protected def split(line : String) : Tuple(String, String)?
            if match = /\A\s*([A-Za-z0-9_.-]+)(?:\s*=\s*|\s+)(.*)\z/.match(line)
                if !grammar.allowEquals && line.lstrip[match[1].size..].lstrip.starts_with?('=')
                    unsafe
                end
                {match[1], match[2]}
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
