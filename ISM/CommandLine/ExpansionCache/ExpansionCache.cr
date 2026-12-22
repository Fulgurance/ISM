module ISM
    class CommandLine
        # One solve has a fixed root set, catalogue, component configuration and security review.
        # Reuse bindings only for the same effective options and selected providers.
        private class ExpansionCache
            alias Signature = Tuple(String, Array(String), Array(String))
            alias Binding = Tuple(Hash(String, String), String, Array(String))
            getter bindings = Hash(Signature, Binding).new
            getter branches = Hash(Tuple(Signature, String), Array(Software::Dependency)).new
            getter stable = Hash(String, Tuple(Array(String), Software::Information, Array(Software::Dependency))).new
        end
    end
end
