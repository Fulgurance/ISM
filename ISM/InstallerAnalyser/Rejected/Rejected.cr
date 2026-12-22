module ISM
  class InstallerAnalyser
    class Rejected < ArgumentError
      getter software : String
      getter source : String
      getter operation : String
      getter advice : String

      def initialize(@software, @source, @operation, reason, @advice = Default::Advice)
        super(reason)
      end
    end
  end
end
