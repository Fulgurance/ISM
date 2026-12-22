module ISM
  module Core::Environment

    def self.bindings(role : String, lines : Array(String))
      result = Hash(String, Tuple(String, String)).new

      lines.each_slice(4) do |group|
        invalid = ArgumentError.new(Core::Environment::Default::Invalid % role)

        unless group.size == 4
          raise invalid
        end
        Core::Environment::Default::Keys.each_with_index do |key, i|
          unless group[i].starts_with?("#{key}: ")
            raise invalid
          end
        end

        name = group[0].lchop("name: ")
        pair = {group[3].lchop("scope: "), group[1].lchop("value: ")}

        unless group[2] == "operation: set" && Default::Rules[role]?.try(&.[name]?) == pair && !result.has_key?(name)
          raise invalid
        end

        result[name] = pair
      end
      result
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
