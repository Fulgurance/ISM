class ISM::Software::Configuration::Parser
    class Ini < KeyValue
        protected def split(line : String) : Tuple(String, String)?
            super || unsafe
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
