module ISM::Core::Security::Policy

    alias D = Default

    def self.values(settings)
        [D::Required, D::Required, D::Required, settings.dependencyImages, settings.dmVerity, settings.vulnerabilityChecks, settings.catalogueFreshness, settings.individualSourceSignatures, settings.filesystemIsolation, settings.processIsolation, settings.networkIsolation, settings.resourceRestrictions, settings.systemCallFiltering, settings.individualCompilationPolicies, settings.individualArgumentRestrictions, settings.compilationMeasurement, settings.compilationAnalysis]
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

        if (settings.individualCompilationPolicies != D::Off && settings.systemCallFiltering == D::Off) ||
           (settings.individualCompilationPolicies == D::Required && settings.systemCallFiltering != D::Required)
            raise ArgumentError.new(ISM::Core::CallFilter::Default::Conflict)
        end

        if (settings.individualArgumentRestrictions != D::Off && settings.individualCompilationPolicies == D::Off) ||
           (settings.individualArgumentRestrictions == D::Required && settings.individualCompilationPolicies != D::Required)
            raise ArgumentError.new(ISM::Core::CallFilter::Default::ArgumentConflict)
        end

        settings.validateSecurity(policy: settings.securityPolicy, severity: settings.securitySeverity)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.history(images, review, settings, metadata = false, empty = false, unavailable = false, signatures = nil, individual = false)
        image = images ? D::Enabled : D::Off
        source = metadata ? D::Skipped : D::Required
        checks = review ? settings.vulnerabilityChecks : D::Off

        if review && unavailable
            checks = D::Unavailable
        end

        build = [settings.filesystemIsolation, settings.processIsolation, settings.networkIsolation,
                 settings.resourceRestrictions, settings.systemCallFiltering, individual ? D::Enabled : D::Off, individual ? settings.individualArgumentRestrictions : D::Off, settings.compilationMeasurement]

        applied = build.map { |state| metadata ? D::Skipped : (state == D::Off ? D::Off : D::Enabled) }
        verified = (metadata || empty) ? D::Skipped : image

        [source, D::Required, D::Required, verified, verified, checks,
         metadata ? D::Skipped : settings.catalogueFreshness,
         metadata ? D::Skipped : (signatures || settings.individualSourceSignatures)].concat(applied).push(D::Skipped).join(D::Separator)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
