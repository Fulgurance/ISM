module ISM
  module Component
    class Registry
      class SelectionError < ArgumentError
        getter action : String
        getter title : String

        def initialize(reason : String, @action : String, @title = Default::InvalidAction)
          super(reason)
        end
      end
    end
  end
end
