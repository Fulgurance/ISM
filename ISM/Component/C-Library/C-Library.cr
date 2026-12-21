module ISM::Component
  module CLibrary
    def self.validate(installed, name, id)
      if installed.any? { |s| s.declarations("COMPONENTS").has_key?(name) && s.fullName != id }
        raise ArgumentError.new("Changing the installed C library requires a system migration.")
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
