module ISM

    class CommandLine

        module SecurityText

            Policy = "Policy"
            Threshold = "     Minimum severity   "
            Advisory = "Advisory"
            Severity = "Severity"
            ScoreLabel = "     CVS Score   "
            Date = "Published"
            Issue = "Issue"
            Fix = "Fixed in"
            Parent = "Required by"
            Reference = "Reference"
            RequiredPatches = "Patches"
            Warning = "Security vulnerabilities detected"
            Refused = "Installation blocked by the security policy. No software was installed."
            Question = "Proceed despite the listed vulnerabilities?"
            Accepted = "    Permission applies only to this installation plan."
            Missing = "No advisory catalogue available"
            Empty = "No applicable advisory declared"
            Vulnerable = "Vulnerable"
            ReviewReason = "Reason"
            ReviewLabel = "Status"
            Review = "Correction requires verification"
            Planned = "Source verification pending"
            Patched = "Verified patch recorded"
            Details = "    %s    Severity: %s    Status: %s"
            IdentifierWidth = 14
            SeverityWidth = 8
            SeverityCount = "    %s: %d"
            Summary = "%d installed versions checked, %d affected, %d unresolved advisories, %d corrected, %d without a catalogue."
            Published = "    Published: %s"
            Patches = "    Required patches: %s"
            Source = "    Reference: %s"
            Fixed = "    Corrected releases: %s"
            Score = "    CVS Score: %s"

            AmbiguousAddition = "Multiple sources match %s. Specify the port and version."
            AdditionRefused = "The security policy blocked the additional source %s."
            Unknown = "No software matches %s."
            Cause = "    %s"


        end

        def beginSecurityPlanning
            @planningSoftware = true
            @securityAssessment = nil
            @securityVersions.clear
            if @settings.targetSecuritySettings.securityPolicy == Core::Security::Assessment::Default::Disabled
                return
            end

            review = Core::Security::Assessment.new(settings: @settings)
            @securityAssessment = review
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Include installed dependencies omitted from the build list, including their own requirements.
        # Example: an installed interpreter can still expose its new consumer to an advisory.
        private def securitySubjects(plan : Array(Software::Information))
            installed = completedInstalledSoftwares.reject do |entry|
                @versionReplacements.has_value?(entry.fullVersionName)
            end.group_by { |entry| entry.fullName.downcase }
            planned = plan.group_by { |entry| entry.fullName.downcase }
            parents = Hash(String, String).new

            plan.each do |consumer|
                consumer.installedChoiceDependencies.each do |dependency|
                    installedRemovalMatches(dependency: dependency, inventory: planned).each do |provider|
                        parents[provider.hiddenName] ||= consumer.colouredFullVersionName
                    end
                end
            end

            subjects = plan.map { |entry| {entry, false, parents.fetch(entry.hiddenName, "")} }
            seen = plan.map { |entry| entry.hiddenName }.to_set
            index = 0

            while index < subjects.size
                software = subjects[index][0]
                index += 1
                software.installedChoiceDependencies.each do |dependency|
                    candidates = installedRemovalMatches(dependency: dependency, inventory: planned)

                    if !candidates.empty?
                        next
                    end

                    matching = installedRemovalMatches(dependency: dependency, inventory: installed)
                    allowed = matching.reject { |entry| blocked?(entry) }

                    if allowed.empty? && !matching.empty?
                        verifyAllowed(software: matching.first)
                    end

                    allowed.each do |entry|
                        if seen.add?(entry.hiddenName)
                            subjects << {entry, true, software.colouredFullVersionName}
                        end
                    end
                end
            end

            return subjects
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Enforce the final merged options once, before compiling or executing any installer.
        def approveSecurityPlan(plan : Array(Software::Information))
            plan.each do |software|
                verifyAllowed(software: software)
            end

            subjects = securitySubjects(plan: plan)
            review = @securityAssessment

            if !review
                return
            end

            review.expected.clear
            displayed = Set(Tuple(String, String, String, String)).new
            warned = false

            subjects.each do |software, installed, parent|
                listed = false

                review.relevant(software: software).each do |entry|
                    if !entry.reaches(threshold: review.threshold)
                        next
                    end

                    state = review.correctionState(software: software, advisory: entry, installed: installed, remember: true)

                    if state == :corrected
                        next
                    end

                    # Check every pass before suppressing repeated warnings for the same release.
                    unless displayed.add?({software.port, software.name, software.version, entry.id})
                        next
                    end

                    unless warned
                        showSecurityWarning(review)
                        warned = true
                    end

                    unless listed
                        puts
                        puts "    #{software.colouredFullVersionName}"
                        listed = true
                    end

                    warningDetails(entry: entry, version: software.version, parent: parent)

                    if state == :review
                        Core::Interface.field(label: SecurityText::ReviewLabel, value: SecurityText::Review, colour: Core::Colour::Default::Amber)
                        showReviewReason(review: review, software: software, entry: entry, installed: installed)
                    end
                end
            end

            unless warned
                return
            end

            confirmSecurityRisk(review: review, refusal: SecurityText::Refused)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # A source archive has no installer patches applied. Check the original release.
        # For example, a fixed installed library cannot clear a finding on a raw GCC addition.
        private def approveAddition(software : Software::Information, review : Core::Security::Assessment?)
            verifyAllowed(software: software)
            if !review
                return
            end

            findings = additionFindings(software: software, review: review)

            if findings.empty?
                return
            end

            showSecurityWarning(review)
            puts
            puts "    #{software.colouredFullVersionName}"

            findings.each do |entry|
                warningDetails(entry, software.version, "")
            end

            confirmSecurityRisk(review: review, refusal: SecurityText::AdditionRefused % software.fullVersionName)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def additionFindings(software : Software::Information, review : Core::Security::Assessment)
            return review.relevant(software: software).select do |entry|
                entry.reaches(threshold: review.threshold)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Keep exact requests and planned dependency versions. For unrelated sources,
        # prefer the newest permitted release without an applicable advisory.
        def additionSource(request : String, owner : Software::Information) : Software::Information
            name = request.downcase

            matches = @softwares.select do |available|
                available.fullName.downcase == name || available.name.downcase == name ||
                    available.versions.any? { |entry| entry.fullVersionName.downcase == name || entry.versionName.downcase == name }
            end

            if matches.size > 1
                raise ArgumentError.new(SecurityText::AmbiguousAddition % request)
            end

            if matches.empty?
                raise ArgumentError.new(SecurityText::Unknown % request)
            end

            review = nil

            if @settings.targetSecuritySettings.securityPolicy != Core::Security::Assessment::Default::Disabled
                review = Core::Security::Assessment.new(settings: @settings)
            end

            entry = selectAddition(available: matches.first, name: name, owner: owner, review: review)

            if !entry.isValid
                raise ArgumentError.new(SecurityText::Unknown % request)
            end

            approveAddition(software: entry, review: review)
            return entry
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def selectAddition(available : AvailableSoftware, name : String, owner : Software::Information,
                                   review : Core::Security::Assessment?) : Software::Information
            exact = available.versions.find do |entry|
                entry.fullVersionName.downcase == name || entry.versionName.downcase == name
            end

            if exact
                return exact
            end

            requirements = additionRequirements(owner: owner, name: available.fullName)

            if !requirements.empty?
                releases = requirements.map do |dependency|
                    key = {dependency.fullName, dependency.versionDescriptor, dependency.options.sort}
                    version = @securityVersions[key]? || dependency.version

                    if version.empty?
                        candidate = available.greatestVersion(condition: dependency.versionDescriptor)

                        if candidate.isValid
                            verifyAllowed(software: candidate)
                        end
                    end

                    version
                end.uniq
                if releases.size != 1
                    raise ArgumentError.new(SecurityText::AmbiguousAddition % name)
                end

                return available.versions.find { |entry| entry.version == releases.first } || Software::Information.new
            end

            versions = available.versions.sort_by { |entry| SemanticVersion.parse(entry.version) }.reverse!
            permitted = versions.reject { |entry| blocked?(software: entry) }

            if review
                permitted.each do |entry|
                    if additionFindings(software: entry, review: review).empty?
                        return entry
                    end
                end
            end

            return permitted.first? || versions.first
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Include active option requirements as well as the base declarations.
        # GCC uses the base library versions even in a pass that builds them internally.
        private def additionRequirements(owner : Software::Information, name : String)
            requirements = owner.dependencies(unsorted: true).dup

            owner.options.each do |option|
                if option.active
                    requirements.concat(option.dependencies(includeInstalled: true))
                end
            end

            return requirements.select { |entry| entry.fullName == name }
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def severityColour(level : String) : Core::Colour::Value
            case level
            when "low" then Core::Colour::Default::Green
            when "medium" then Core::Colour::Default::Yellow
            when "high" then Core::Colour::Default::Amber
            when "critical" then Core::Colour::Default::SoftRed
            else Core::Colour::Default::DarkGray
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def showSecurityWarning(review : Core::Security::Assessment)
            policyColour = case review.policy
                           when Core::Security::Assessment::Default::Strict then Core::Colour::Default::SoftRed
                           when Core::Security::Assessment::Default::Interactive then Core::Colour::Default::Amber
                           when "permissive" then Core::Colour::Default::Blue
                           else Core::Colour::Default::DarkGray
                           end

            puts
            puts Core::Notification.errorHeading(SecurityText::Warning, installation: true)
            puts
            policy = review.policy.capitalize.colorize(policyColour)
            threshold = review.threshold.capitalize.colorize(severityColour(review.threshold))
            Core::Interface.field(SecurityText::Policy, "#{policy}#{SecurityText::Threshold}#{threshold}")
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Interactive approvals require a terminal. A background task must fail closed.
        private def confirmSecurityRisk(review : Core::Security::Assessment, refusal : String)
            if review.policy == Core::Security::Assessment::Default::Strict
                raise ArgumentError.new(refusal)
            end

            if review.policy == Core::Security::Assessment::Default::Interactive
                if !STDIN.tty? || !STDOUT.tty?
                    raise ArgumentError.new(refusal)
                end

                Core::Notification.printWarningQuestion(question: SecurityText::Question)
                if !getUserAgreement
                    raise ArgumentError.new(refusal)
                end

                puts SecurityText::Accepted
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def warningDetails(entry, version, parent)
            severity = severityColour(entry.severity)
            level = entry.severity.capitalize.colorize(severity).to_s

            unless entry.score.empty?
                level += SecurityText::ScoreLabel + entry.score.colorize(severity).to_s
            end
            puts
            Core::Interface.field(SecurityText::Advisory, entry.id, Core::Colour::Default::Purple)
            Core::Interface.field(SecurityText::Severity, level)

            unless entry.date.empty?
                Core::Interface.field(SecurityText::Date, entry.date, Core::Colour::Default::Blue)
            end
            Core::Interface.field(SecurityText::Issue, entry.title)

            unless entry.requiredPatches.empty?
                Core::Interface.field(SecurityText::RequiredPatches, entry.requiredPatches.join(", "), Core::Colour::Default::Purple)
            end

            unless entry.fixedVersions.empty?
                branch = version.split('.').first(2)
                fixes = entry.fixedVersions.select { |release| release.split('.').first(2) == branch }

                if fixes.empty?
                    fixes = entry.fixedVersions
                end
                Core::Interface.field(SecurityText::Fix, fixes.join(", "), Core::Colour::Default::Green)
            end

            unless parent.empty?
                Core::Interface.field(SecurityText::Parent, parent)
            end

            unless entry.referenceUrl.empty?
                Core::Interface.field(SecurityText::Reference, entry.referenceUrl, Core::Colour::Default::Lavender)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def showReviewReason(review, software, entry, installed)
            reason = review.reviewReason(software: software, advisory: entry, installed: installed)

            if reason
                Core::Interface.field(label: SecurityText::ReviewReason, value: reason, colour: Core::Colour::Default::Amber)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def showAdvisory(entry : Core::Security::Vulnerability, status : String)
            colour = Core::Colour::Default::Green

            if status == SecurityText::Vulnerable
                colour = Core::Colour::Default::SoftRed
            elsif status == SecurityText::Review
                colour = Core::Colour::Default::Amber
            end

            severity = severityColour(entry.severity)
            identifier = entry.id.ljust(SecurityText::IdentifierWidth).colorize(Core::Colour::Default::Purple)
            level = entry.severity.ljust(SecurityText::SeverityWidth).colorize(severity)
            puts SecurityText::Details % {identifier, level, status.colorize(colour)}
            puts SecurityText::Cause % entry.title.colorize(Core::Colour::Default::Green)

            if !entry.description.empty?
                puts SecurityText::Cause % entry.description.colorize(Core::Colour::Default::Green)
            end

            if !entry.date.empty?
                puts SecurityText::Published % entry.date.colorize(Core::Colour::Default::Blue)
            end

            if !entry.requiredPatches.empty?
                puts SecurityText::Patches % entry.requiredPatches.join(", ") { |value| value.colorize(Core::Colour::Default::Purple).to_s }
            end

            if !entry.score.empty?
                puts SecurityText::Score % entry.score.colorize(severity)
            end

            if !entry.fixedVersions.empty?
                puts SecurityText::Fixed % entry.fixedVersions.join(", ") { |value| value.colorize(Core::Colour::Default::Green).to_s }
            end

            if !entry.referenceUrl.empty?
                puts SecurityText::Source % entry.referenceUrl.colorize(Core::Colour::Default::Lavender)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Audit uses recorded patches, even when the currently available recipe has changed.
        def auditSecurity
            review = Core::Security::Assessment.new(settings: @settings)
            installed = completedInstalledSoftwares
            exposed = 0
            affected = 0
            corrected = 0
            missing = 0
            totals = Hash(String, Int32).new(0)

            installed.each do |software|
                if review.catalogue(software: software).empty?
                    missing += 1
                    next
                end

                before = exposed

                review.relevant(software: software).each do |entry|
                    state = review.correctionState(software: software, advisory: entry, installed: true)

                    if state == :corrected
                        corrected += 1
                    else
                        if exposed == before
                            puts "    #{software.colouredFullVersionName}"
                            affected += 1
                        end

                        exposed += 1
                        totals[entry.severity] += 1
                        status = SecurityText::Vulnerable

                        if state == :review
                            status = SecurityText::Review
                        end

                        showAdvisory(entry: entry, status: status)

                        if state == :review
                            showReviewReason(review: review, software: software, entry: entry, installed: true)
                        end
                    end
                end
            end

            puts SecurityText::Summary % {installed.size, affected, exposed, corrected, missing}
            levels = Core::Security::Vulnerability::Default::Levels.reverse
            levels << Core::Security::Vulnerability::Default::Unknown
            levels.each do |level|
                if totals[level] > 0
                    puts SecurityText::SeverityCount % {level.capitalize, totals[level]}
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Show every matching installed release plus the versions still in the port.
        def showVulnerabilities(request : String)
            review = Core::Security::Assessment.new(settings: @settings)
            installed = completedInstalledSoftwares
            all = installed + @softwares.flat_map { |available| available.versions }

            matches = all.select do |software|
                [software.name, software.versionName, software.fullName, software.fullVersionName].any? do |name|
                    name.downcase == request.downcase
                end
            end

            if matches.empty?
                raise ArgumentError.new(SecurityText::Unknown % request.inspect)
            end

            matches.uniq { |entry| entry.fullVersionName }.each do |software|
                puts
                Core::Notification::CatalogueDisplay.title(software)
                entries = review.relevant(software: software)

                if entries.empty?
                    puts review.catalogue(software: software).empty? ? SecurityText::Missing : SecurityText::Empty
                end

                recorded = installed.any? { |item| item.fullVersionName == software.fullVersionName }

                entries.each do |entry|
                    status = SecurityText::Vulnerable

                    state = review.correctionState(software: software, advisory: entry, installed: recorded)

                    if state == :review
                        status = SecurityText::Review
                    elsif state == :corrected
                        status = SecurityText::Planned

                        if recorded
                            status = SecurityText::Patched
                        end
                    end

                    puts
                    showAdvisory(entry: entry, status: status)

                    if state == :review
                        showReviewReason(review: review, software: software, entry: entry, installed: recorded)
                    end

                    unless entry.affectedVersions.empty?
                        Core::Display.heading("Affected versions")
                        entry.affectedVersions.each do |range|
                            puts "      #{Core::Display.safe(range).colorize(Core::Colour::Default::Purple)}"
                        end
                    end
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
