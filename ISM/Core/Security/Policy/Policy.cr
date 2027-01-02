module ISM::Core::Security::Policy

    alias D = Default

    def self.values(settings)
        [D::Required, D::Required, D::Required, settings.dependencyIntegrity, settings.vulnerabilityChecks, settings.catalogueFreshness, settings.filesystemIsolation, settings.processIsolation, settings.networkIsolation, settings.resourceRestrictions, settings.systemCallFiltering, settings.individualCompilationPolicies, settings.individualArgumentRestrictions, settings.compilationMeasurement, settings.compilationAnalysis, settings.dependencyPreverification, settings.kernelDependencyVerification, settings.workspaceIntegrity, D::Required, D::Required, settings.storageRecovery, D::Required]
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.validate(settings)
        unless values(settings: settings).all? { |state| D::States.includes?(state) } && (settings.securityProfile.empty? || D::Name.matches?(settings.securityProfile.rchop(D::Custom)))
            raise ArgumentError.new(D::Invalid)
        end

        Storage::Recovery.validatePath(path: settings.recoveryPath)
        Resolution.validate(settings: settings)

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

    def self.history(dependencySession, review, settings, metadata = false, empty = false, unavailable = false, individual = false, evidence = D::None, protection = D::Skipped)
        image = dependencySession ? D::Enabled : D::Off
        source = metadata ? D::Skipped : D::Required
        checks = review ? settings.vulnerabilityChecks : D::Off

        if review && unavailable
            checks = D::Unavailable
        end

        build = [settings.filesystemIsolation, settings.processIsolation, settings.networkIsolation,
                 settings.resourceRestrictions, settings.systemCallFiltering, individual ? D::Enabled : D::Off, individual ? settings.individualArgumentRestrictions : D::Off, settings.compilationMeasurement]

        applied = build.map { |state| metadata ? D::Skipped : (state == D::Off ? D::Off : D::Enabled) }
        verified = (metadata || empty) ? D::Skipped : ((evidence.starts_with?(D::Fuse) || evidence.starts_with?(D::Copy) || evidence.starts_with?(D::FsFiles)) && settings.dependencyIntegrity != D::Off ? D::ReducedMode : image)

        scan = dependencySession && !metadata && !empty ? (settings.dependencyPreverification == D::Off ? D::Off : D::Enabled) : D::Skipped

        kernel = if metadata || empty || settings.dependencyIntegrity == D::Off
                     D::Skipped
                 elsif evidence.starts_with?(D::Fuse) || evidence.starts_with?(D::Copy)
                     D::Off
                 else
                     D::Enabled
                 end

        [source, D::Required, D::Required, verified, checks,
         metadata ? D::Skipped : settings.catalogueFreshness].concat(applied).push(D::Skipped).push(scan).push(kernel).push(metadata ? D::Skipped : settings.workspaceIntegrity).push(metadata ? D::Skipped : D::Required).push(protection).push(D::Skipped).push(D::Skipped).push(evidence).join(D::Separator)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
