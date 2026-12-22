module ISM::Core::Environment

    alias Declaration = ISM::Software::ProvidedEnvironmentVariable::Default
    alias Providers = Array(ISM::Software::Information)
    alias Values = Hash(String, String)

    def self.settingsPath(root)
        File.join(root, ISM::Path::PlanDirectory, Default::Preferences)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.validate(name, value)
        if Default::Flags.includes?(name)
            unless Default::AllowedFlags.matches?(value)
                raise ArgumentError.new(Default::InvalidChoice)
            end
        elsif !Declaration::Directories.includes?(name) || !Declaration::SafePath.matches?(value) ||
              value.split('/').any? { |part| part == "." || part == ".." }
            raise ArgumentError.new(Default::InvalidChoice)
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.preferences(root)
        path = settingsPath(root: root)
        values = Values.new

        if File.exists?(path)
            ISM::PatchInformation.readRegular(path).each_line do |line|
                name, _, value = line.partition('=')
                validate(name: name, value: value)

                if values.has_key?(name)
                    raise ArgumentError.new(Default::InvalidChoice)
                end

                values[name] = value
            end
        end
        values
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end

    def self.publish(root, providers, choices)
        profile = File.join(root, Default::Profile)
        marker = File.join(root, ISM::Path::PlanDirectory, Default::Marker)
        content = Resolution.new.resolve(providers: providers, scope: Declaration::System, preferences: choices, root: root, verify: true).render

        if File.symlink?(profile) || File.symlink?(marker)
            raise ArgumentError.new(Default::Changed % Default::Profile)
        end

        if content.empty? && !File.exists?(marker)
            return
        end

        current = File.info?(profile, follow_symlinks: false)
        previous = File.exists?(marker) ? ISM::PatchInformation.readRegular(marker) : nil

        if current
            unless current.file? && previous && File.realpath(profile) == profile &&
                   Digest::SHA256.new.file(profile).hexfinal == previous
                raise ArgumentError.new(Default::Changed % Default::Profile)
            end

            if previous == Digest::SHA256.hexdigest(content)
                return
            end
        elsif previous
            raise ArgumentError.new(Default::Changed % Default::Profile)
        end

        if content.empty?
            File.delete(profile)
            File.delete(marker)
        else
            ISM::Component::Managed.atomic(path: profile, content: content)
            ISM::Component::Managed.atomic(path: marker, content: Digest::SHA256.hexdigest(content))
        end
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
