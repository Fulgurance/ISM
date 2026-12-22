module ISM
    module Core
        module Security

            # Keep advisory lookups local to the current operation.
            class Assessment

                module Default

                    TrustFile = "AdvisoryTrust.inf"
                    TrustError = "Missing, expired or changed advisory catalogue for %s. Review the trusted SHA-512 digest."
                    InvalidPatch = "The applied patch sequence differs from the approved security plan for %s."
                    UnknownScope = "Cannot determine files changed by patch %s"
                    ChangedAgain = "%s also changes %s"
                    Disabled = "disabled"
                    Strict = "strict"
                    Interactive = "interactive"

                end

                getter policy : String
                getter threshold : String
                getter architecture : String
                getter expected = Hash(String, String).new

                def initialize(settings : CommandLine::Settings)
                    target = settings.targetSecuritySettings
                    @root = settings.rootPath
                    @policy = target.securityPolicy
                    @threshold = target.securitySeverity
                    @architecture = target.systemTargetArchitecture
                    ISM::Error.guard { settings.validateSecurity(policy: @policy, severity: @threshold) }
                    @pins = Hash(String, String).new
                    ISM::Error.guard { loadTrust(path: File.join(File.dirname(CommandLine::Settings.filePath), Default::TrustFile)) }
                    @catalogues = Hash(String, Array(Vulnerability)).new
                    @verified = Hash(Tuple(String, Array(String)), Array(PatchInformation::Applied)).new
                end

                # Optional administrator trust anchors live outside the downloaded ports.
                # Each line under CATALOGUES contains a full software name, expiry date and SHA-512.
                private def loadTrust(path : String)
                    if !File.info?(path, follow_symlinks: false)
                        return
                    end

                    document = Data.parse(content: PatchInformation.readRegular(path: path), source: path)
                    document.validateSections("CATALOGUES")
                    entries = document.section("CATALOGUES")

                    if !entries || entries.children.empty?
                        raise ArgumentError.new(Default::TrustError % path)
                    end

                    entries.children.each do |line|
                        fields = line.text.split

                        if fields.size != 3 || !line.children.empty? || !PatchInformation::Default::DigestPattern.matches?(fields[2]) ||
                           @pins.has_key?(fields[0]) || Time.parse_utc(fields[1], "%F") + 1.day <= Time.utc
                            raise ArgumentError.new(Default::TrustError % path)
                        end

                        @pins[fields[0]] = fields[2].downcase
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # A missing catalogue means no declarations. A malformed catalogue fails the operation.
                def catalogue(software : Software::Information) : Array(Vulnerability)
                    return @catalogues[software.fullName] ||= begin
                        path = File.join(@root, Path::SoftwaresDirectory, software.port, software.name, Vulnerability::Default::Filename)
                        pin = @pins[software.fullName]?

                        if File.info?(path, follow_symlinks: false)
                            content = PatchInformation.readRegular(path: path)

                            if pin && Digest::SHA512.hexdigest(content) != pin
                                raise ArgumentError.new(Default::TrustError % software.fullName)
                            end

                            Vulnerability.parseCatalogue(path: path, content: content)
                        elsif pin
                            raise ArgumentError.new(Default::TrustError % software.fullName)
                        else
                            Array(Vulnerability).new
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Advisory truth is fixed for one assessment. Patch verification and approval stay live.
                @eligibility = Hash(Tuple(String, Array(String)), Array(Vulnerability)).new

                def relevant(software : Software::Information) : Array(Vulnerability)
                    entries = catalogue(software: software)

                    if entries.empty?
                        return entries
                    end
                    key = {software.fullVersionName, software.options.compact_map { |option| 
                        if option.active
                            option.name
                        end
                     }}
                    @eligibility[key] ||= entries.select do |entry|
                        entry.affected(version: software.version) && entry.applies(software: software, architecture: @architecture)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Cache the ordered evidence for this plan without retaining patch payloads.
                private def verifiedPatches(software : Software::Information)
                    options = software.toSoftwareDependency.options.sort

                    return @verified[{software.fullVersionName, options}] ||= PatchInformation.plan(software: software).map(&.record)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # An unknown scope cannot rule out an edit to the corrected source.
                private def overlapReason(records : Array(PatchInformation::Applied), required : Array(String)) : String?
                    protectedFiles = Set(String).new
                    unknown = nil

                    records.each do |record|
                        if required.includes?(record.id) && !record.local
                            if record.changedFiles.empty?
                                unknown = record.id
                            end

                            protectedFiles.concat(record.changedFiles)
                        elsif unknown
                            return Default::UnknownScope % unknown
                        elsif !protectedFiles.empty?
                            if record.changedFiles.empty?
                                return Default::UnknownScope % record.id
                            end

                            file = record.changedFiles.find { |path| protectedFiles.includes?(path) }

                            if file
                                return Default::ChangedAgain % {record.id, file}
                            end
                        end
                    end

                    return nil
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def reviewReason(software : Software::Information, advisory : Vulnerability, installed : Bool) : String?
                    records = software.appliedPatches

                    if !installed
                        records = verifiedPatches(software: software)
                    end

                    return overlapReason(records: records, required: advisory.requiredPatches)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def correctionState(software : Software::Information, advisory : Vulnerability, installed : Bool, remember : Bool = false) : Symbol
                    if advisory.requiredPatches.empty?
                        return :missing
                    end

                    records = software.appliedPatches

                    if !installed || advisory.patchChecksums.empty?
                        if !File.file?(software.filePath)
                            return :missing
                        end

                        planned = verifiedPatches(software: software)

                        if !installed
                            records = planned
                        end
                    end

                    advisory.requiredPatches.each_with_index do |id, index|
                        matches = records.select { |record| record.id == id }
                        record = matches.first?

                        if matches.size != 1 || !record || record.local || !record.cves.includes?(advisory.id)
                            return :missing
                        end

                        if advisory.patchChecksums.empty?
                            if !planned.try(&.includes?(record))
                                return :missing
                            end
                        elsif advisory.patchChecksums[index].downcase != record.checksum
                            return :missing
                        end
                    end

                    if installed
                        digest = Assessment.sequenceDigest(records: records)

                        if records.any? { |record| advisory.requiredPatches.includes?(record.id) && record.verifiedSequence != digest }
                            return :review
                        end
                    end

                    if remember && !installed
                        @expected[software.patchSelectionKey] = Assessment.sequenceDigest(records: records)
                    end

                    return :corrected
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def corrected(software : Software::Information, advisory : Vulnerability, installed : Bool, remember : Bool = false) : Bool
                    return correctionState(software: software, advisory: advisory, installed: installed, remember: remember) == :corrected
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def exposed(software : Software::Information, installed : Bool) : Bool
                    return relevant(software: software).any? do |entry|
                        entry.reaches(threshold: @threshold) && !corrected(software: software, advisory: entry, installed: installed)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # A verified backport can make a reinstall of the same release necessary.
                def needsRepair(installed : Software::Information, incoming : Software::Information) : Bool
                    if incoming.passEnabled || catalogue(software: installed).empty?
                        return false
                    end

                    return relevant(software: installed).any? do |entry|
                        entry.reaches(threshold: @threshold) && !entry.requiredPatches.empty? &&
                            !corrected(software: installed, advisory: entry, installed: true) &&
                            corrected(software: incoming, advisory: entry, installed: false)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Only replace an automatic group default. Never change an explicit selection.
                # Example: a group can omit its default when its minimum is zero.
                def saferDefaults(software : Software::Information, requested : Set(String), selected : Array(String))
                    if software.isConfigured || catalogue(software: software).empty?
                        return
                    end

                    software.optionGroups.each do |group|
                        if group.options.any? { |member| requested.includes?(member) }
                            next
                        end
                        current = group.options.select { |member| selected.includes?(member) }

                        unless current.size == 1
                            next
                        end
                        fallback = current.first

                        trial = software.clone

                        trial.options.each do |option|
                            if group.options.includes?(option.name)
                                option.active = option.name == fallback
                            end
                        end

                        if !exposed(software: trial, installed: false)
                            next
                        end

                        trial.disableOption(fallback)
                        if group.minimum == 0 && !exposed(software: trial, installed: false)
                            selected.delete(fallback)
                            next
                        end

                        alternatives = group.defaultOption.empty? ? group.automaticOptions(software) : group.options

                        alternatives.each do |name|
                            if name == fallback
                                next
                            end

                            trial.enableOption(name)
                            if !exposed(software: trial, installed: false)
                                selected.delete(fallback)
                                selected << name
                                break
                            end

                            trial.disableOption(name)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # An explicit provider always wins. Only infer a choice when an advisory
                # excludes another interchangeable provider and one clear candidate remains.
                def chooseProvider(software : Software::Information)
                    software.getMissingSelectedDependencies.each do |group|
                        choices = software.dependencies(unsorted: true).select do |dependency|
                            group.includes?(dependency.fullName)
                        end

                        if choices.size != group.size || choices.size < 2
                            next
                        end

                        safe = Array(String).new
                        rejected = false

                        choices.each do |dependency|
                            candidate = dependency.information

                            if !candidate.isValid
                                next
                            end

                            if exposed(software: candidate, installed: false)
                                rejected = true
                            else
                                safe << dependency.fullName
                            end
                        end

                        if rejected && safe.size == 1
                            software.selectedDependencies << safe.first
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Preserve exact requests and the ordinary winner when no safer release qualifies.
                # Example: a minimum of 3.12.0 must never select 3.11.9.
                def prefer(available : AvailableSoftware, selected : Software::Information, requirement : String = "",
                           options : Array(String) = Array(String).new, minimum : SemanticVersion? = nil) : Software::Information
                    if !selected.isValid || catalogue(software: selected).empty?
                        return selected
                    end

                    if !requirement.empty? && !requirement.includes?('>') && !requirement.includes?('<')
                        return selected
                    end

                    candidates = available.versions

                    if !requirement.empty? && requirement != ">=0.0.0"
                        candidates = available.getVersionsByCondition(condition: requirement)
                    end

                    ordered = candidates.sort_by { |entry| SemanticVersion.parse(entry.version) }.reverse
                    ordered.unshift(selected)
                    ordered.uniq { |entry| entry.version }.each do |candidate|
                        if minimum && SemanticVersion.parse(candidate.version) <= minimum
                            next
                        end

                        if !options.all? { |name| candidate.optionExist(name) }
                            next
                        end

                        effective = candidate.clone

                        options.each do |name|
                            effective.enableOption(name)
                        end

                        if !exposed(software: effective, installed: false)
                            return candidate
                        end
                    end

                    return selected
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Bind every ordered record without embedding the entire patch list in task source.
                def self.sequenceDigest(records : Array(PatchInformation::Applied)) : String
                    evidence = records.map do |record|
                        {record.id, record.checksum, record.local, record.stripLevel, record.cves, record.changedFiles}
                    end

                    return Digest::SHA512.hexdigest(evidence.inspect)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # The generated task checks the actual bytes recorded by the installer after patching.
                def self.verifyApplied(software : Software::Information, required : String)
                    records = software.appliedPatches

                    if required != sequenceDigest(records: records) ||
                       records.any? { |record| !record.local && !record.cves.empty? && record.verifiedSequence != required }
                        raise ArgumentError.new(Default::InvalidPatch % software.fullVersionName)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end

    class CommandLine

        getter securityAssessment : Core::Security::Assessment?
        getter securityVersions = Hash(Tuple(String, String, Array(String)), String).new

        # The generated installer reuses the dependency selections approved in the parent process.
        def securityVersion(dependency : Software::Dependency) : String
            review = @securityAssessment

            if !@planningSoftware && !review && @securityVersions.empty?
                return getAvailableSoftware(dependency.fullName).greatestVersion(condition: dependency.versionDescriptor).version
            end

            key = {dependency.fullName, dependency.versionDescriptor, dependency.options.sort}
            pinned = @securityVersions[key]?
            available = permitted(getAvailableSoftware(dependency.fullName))

            if pinned && available.versions.any? { |entry| entry.version == pinned }
                return pinned
            end

            graph = @dependencyGraph
            selected = graph ? graph.select(dependency, available) : available.greatestVersion(condition: dependency.versionDescriptor)

            if !review
                return selected.version
            end

            preferred = review.prefer(available: available, selected: selected, requirement: dependency.versionDescriptor, options: dependency.options)

            if preferred.version != selected.version
                @securityVersions[key] = preferred.version
            end

            return preferred.version
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
