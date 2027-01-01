module ISM

    module CommandLine::Context

        private def kernelSources
            @installedSoftwares.select { |software| software.kernelSourcesCandidate && software.isKernelSources }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # An unavailable installer must never make a recorded owner disappear.
        private def headerOwner
            owners = @installedSoftwares.select(&.ownsKernelHeaders)

            owners.each do |owner|
                unless owner.kernelSourcesCandidate && owner.isKernelSources
                    raise IO::Error.new("Cannot verify the Linux API header provider #{owner.fullVersionName}. Check #{owner.requireFilePath}.")
                end
            end
            if owners.size > 1
                raise IO::Error.new("Multiple Linux API header providers recorded")
            end
            owners.first?
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def latestSources(name : String, excluding = Set(String).new)
            eligible = kernelSources.select do |item|
                (name.empty? || item.fullName.compare(name, case_insensitive: true) == 0) &&
                    item.architectures.includes?(@hostSettings.architecture) && !blocked?(item) &&
                    !excluding.includes?(item.fullVersionName) && !@pendingSoftwareInstallations.includes?(item.fullVersionName)
            end

            if eligible.map(&.fullName).uniq.size > 1
                raise IO::Error.new("Multiple kernel sources available. Select a header provider.")
            end

            eligible.max_by?(&.versionRank)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def headerCandidate(incoming : Software::Information)
            excluded = Set{incoming.fullVersionName}

            replacedVersion(incoming).try { |item| excluded << item.fullVersionName }

            if owner = headerOwner
                if owner.fullName != incoming.fullName && !excluded.includes?(owner.fullVersionName)
                    return owner
                end
            end

            latest = latestSources(incoming.fullName, excluded)

            if latest && latest.versionRank > incoming.versionRank
                return latest
            end
            incoming
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def exportsKernelHeaders(incoming : Software::Information) : Bool
            headerCandidate(incoming).try(&.fullVersionName) == incoming.fullVersionName
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def regenerateHeaders(provider : Software::Information)
            verifyAllowed(provider)
            if @hostSettings.vulnerabilityChecks != Core::Security::Policy::Default::Off
                review = Core::Security::Assessment.new(@hostSettings)

                if review.exposed(provider, installed: true)
                    approveAddition(provider, review)
                end
            end

            relative = KernelHeaders.sourceDirectory(provider)
            directory = File.join(File.realpath(@hostSettings.targetPath), relative)
            makefile = File.join(directory, KernelHeaders::Default::Makefile)
            record = provider.installedFiles.find { |file| file.path == "#{relative}/#{KernelHeaders::Default::Makefile}" }

            unless record && record.checksum && File.realpath(directory) == directory &&
                   Software::Information::InstalledFile.capture(record.path, makefile).try(&.checksum) == record.checksum
                raise IO::Error.new("Cannot verify installed kernel Makefile at #{makefile}")
            end

            source = targetSystemInformation.handleChroot ? relative : directory

            KernelHeaders.generate(self, source) do |output|
                KernelHeaders.new(provider, headerOwner, output, @installedSoftwares)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareHeaderTransfer(incoming : Software::Information, stagedRoot : String)
            provider = headerCandidate(incoming)

            unless provider
                return
            end
            if provider.fullVersionName == incoming.fullVersionName
                transfer = KernelHeaders.new(provider, headerOwner, File.join(stagedRoot, KernelHeaders::Default::IncludeDirectory), @installedSoftwares)
            else
                if provider.fullVersionName == headerOwner.try(&.fullVersionName)
                    return
                end

                transfer = regenerateHeaders(provider)
            end

            root = File.realpath(@hostSettings.targetPath)
            transfer.check(root, Software::SecurityMetadata::MountGuard.new(root))
            transfer
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def publishKernelHeaders(transfer : KernelHeaders)
            root = File.realpath(@hostSettings.targetPath)
            privileged = targetSystemInformation.handleChroot || root == "/"

            if privileged
                metadata = Software::SecurityMetadata.new(self)
            end

            guard = metadata.try(&.mountGuard) || Software::SecurityMetadata::MountGuard.new(root)
            provider = @installedSoftwares.find! { |item| item.fullVersionName == transfer.provider.fullVersionName }

            previous = transfer.previous

            if privileged
                map = provider.securityMap
            end
            updateInstalledRecords do
                transfer.publish(root, guard, metadata, map) do |records|
                    original = provider.installedFiles
                    remaining = original.reject { |file| KernelHeaders.exported?(file.path) }
                    replaceInstalledFileList(provider, remaining + records)
                    if previous && previous.fullVersionName != provider.fullVersionName
                        begin
                            replaceInstalledFileList(previous, previous.installedFiles.reject { |file| KernelHeaders.exported?(file.path) })
                        rescue exception
                            replaceInstalledFileList(provider, original)
                            raise exception
                        end
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # An explicit component selection can change flavour even if its sources
        # are already installed. A parallel source installation cannot do this.
        def selectKernelSources(name : String)
            provider = latestSources(name) || raise IO::Error.new("No installed kernel sources for #{name}")
            KernelSettings.save(provider)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def refreshKernelSelection(previous : Software::Information, incoming : Software::Information)
            if selectedKernel(identityOnly: true).fullVersionName == previous.fullVersionName
                KernelSettings.save(incoming)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def prepareKernelRemoval(packages : Array(Software::Information))
            removed = packages.map(&.fullVersionName).to_set

            unless @installedSoftwares.any? do |item|
                removed.includes?(item.fullVersionName) && (item.ownsKernelHeaders || (item.kernelSourcesCandidate && item.isKernelSources))
            end
                return
            end

            selected = selectedKernel(identityOnly: true)

            if owner = headerOwner
                if removed.includes?(owner.fullVersionName)
                    fallback = latestSources("", removed)

                    unless fallback
                        raise IO::Error.new("Select another kernel source provider before removing #{owner.fullVersionName}.")
                    end
                    publishKernelHeaders(regenerateHeaders(fallback))
                    packages.each do |item|
                        if item.fullVersionName == owner.fullVersionName
                            item.installedFiles = owner.installedFiles
                        end
                    end
                end
            end
            if removed.includes?(selected.fullVersionName)
                replacement = latestSources(selected.fullName, removed) || raise IO::Error.new("No replacement kernel selected.")
                KernelSettings.save(replacement)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
