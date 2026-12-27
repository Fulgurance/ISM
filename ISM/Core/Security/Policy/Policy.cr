module ISM::Core::Security::Policy

    alias D = Default

    def self.values(settings)
        [D::Required, D::Required, D::Required, settings.dependencyImages, settings.dmVerity, settings.vulnerabilityChecks, settings.catalogueFreshness, settings.individualSourceSignatures, settings.filesystemIsolation, settings.processIsolation, settings.networkIsolation, settings.resourceRestrictions]
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.validate(settings)
        unless values(settings: settings).all? { |state| D::States.includes?(state) } && (settings.securityProfile.empty? || D::Name.matches?(settings.securityProfile.rchop(D::Custom)))
            raise ArgumentError.new(D::Invalid)
        end

        if (settings.dependencyImages == D::Off) != (settings.dmVerity == D::Off) || (settings.dependencyImages == D::Required && settings.dmVerity != D::Required)
            raise ArgumentError.new(D::Conflict)
        end

        settings.validateSecurity(policy: settings.securityPolicy, severity: settings.securitySeverity)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.history(images, review, settings, metadata = false, empty = false, unavailable = false, signatures = nil)
        image = images ? D::Enabled : D::Off
        source = metadata ? D::Skipped : D::Required
        checks = review ? settings.vulnerabilityChecks : D::Off

        if review && unavailable
            checks = D::Unavailable
        end

        [source, D::Required, D::Required, (metadata || empty) ? D::Skipped : image, (metadata || empty) ? D::Skipped : image, checks, metadata ? D::Skipped : settings.catalogueFreshness, metadata ? D::Skipped : (signatures || settings.individualSourceSignatures)].concat(values(settings: settings).last(4).map { |state| metadata ? D::Skipped : (state == D::Off ? D::Off : D::Enabled) }).join(D::Separator)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
