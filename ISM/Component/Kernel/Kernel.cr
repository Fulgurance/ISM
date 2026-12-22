module ISM::Component
  module Kernel
    Release = /\A[0-9][a-zA-Z0-9_.+-]{0,63}\z/

    def self.suffix(source)
      source.declarations("COMPONENTS").values.compact_map { |fields| fields["localVersion"]? }.first?
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.configure(text, source)
      unless value = suffix(source)
        return text
      end

      lines = text.lines.reject { |line| line.matches?(/^(# )?CONFIG_LOCALVERSION(_AUTO)?[ =]/) }
      lines.join("\n") + "\nCONFIG_LOCALVERSION=\"#{value}\"\n# CONFIG_LOCALVERSION_AUTO is not set\n"
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.verify(source, release, image)
      unless Release.matches?(release) && image.matches?(/\A[\w.-]+(?:\/[\w.-]+)*\z/) && image.split('/').none? { |part| part == ".." || part == "." }
        raise ArgumentError.new("Invalid kernel release or image path")
      end
      if value = suffix(source)
        unless release.ends_with?(value)
          raise ArgumentError.new("Kernel release #{release} lacks #{value}")
        end
      end

      expected = source.version.split('-').first.sub(/\.0$/, "")

      unless release.starts_with?(expected) && release[expected.size]?.try(&.ascii_number?) != true
        raise ArgumentError.new("Unexpected kernel release #{release}")
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
