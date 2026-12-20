module ISM::Component
  module Kernel
    Release = /\A[0-9][a-zA-Z0-9_.+-]{0,63}\z/

    def self.suffix(source)
      source.declarations("COMPONENTS").values.compact_map { |fields| fields["localVersion"]? }.first?
    end

    def self.configure(text, source)
      return text unless value = suffix(source)
      lines = text.lines.reject { |line| line.matches?(/^(# )?CONFIG_LOCALVERSION(_AUTO)?[ =]/) }
      lines.join("\n") + "\nCONFIG_LOCALVERSION=\"#{value}\"\n# CONFIG_LOCALVERSION_AUTO is not set\n"
    end

    def self.verify(source, release, image)
      unless Release.matches?(release) && image.matches?(/\A[\w.-]+(?:\/[\w.-]+)*\z/) && image.split('/').none? { |part| part == ".." || part == "." }
        raise ArgumentError.new("Invalid kernel release or image path")
      end
      if value = suffix(source)
        raise ArgumentError.new("Kernel release #{release} lacks #{value}") unless release.ends_with?(value)
      end
      expected = source.version.split('-').first.sub(/\.0$/, "")
      raise ArgumentError.new("Unexpected kernel release #{release}") unless release.starts_with?(expected) && release[expected.size]?.try(&.ascii_number?) != true
    end
  end
end
