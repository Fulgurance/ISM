module ISM::Component
  class Registry
    class RequiredChoice < Software::ComponentCondition::Failure
      getter action : String
      getter title : String

      def initialize(reason : String, @action : String, @title : String)
        super(reason)
      end
    end
  end
end
