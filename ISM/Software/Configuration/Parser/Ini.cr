class ISM::Software::Configuration::Parser
    class Ini < KeyValue
        protected def split(line : String) : Tuple(String, String)?
            super || unsafe
        end
    end
end
