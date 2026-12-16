module ISM

    class CommandLine

        module SecurityText

            Warning = "Security vulnerabilities detected"
            Refused = "Installation blocked by the security policy. No software was installed."
            Question = "Proceed with this installation despite the listed vulnerabilities?"
            Accepted = "Permission applies only to this installation plan."
            Missing = "No advisory catalogue available"
            Empty = "No applicable advisory declared"
            Vulnerable = "Vulnerable"
            Planned = "Correction planned"
            Patched = "Verified patch recorded"
            Details = "    %s  %s  %s"
            SeverityCount = "    %s: %d"
            Summary = "%d installed versions checked, %d affected, %d unresolved advisories, %d corrected, %d without a catalogue."
            Published = "    Published: %s"
            Patches = "    Required patches: %s"
            Source = "    Reference: %s"
            Fixed = "    Corrected releases: %s"
            Score = "    CVSS: %s"
            Required = "    Required by: %s"
            Unknown = "No software matches %s."
            Cause = "    %s"
            Rules = "    Policy: %s    Minimum severity: %s"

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
            count = 0
            subjects.each do |software, installed, parent|
                review.relevant(software: software).each do |entry|
                    if !entry.reaches(threshold: review.threshold) ||
                       review.corrected(software: software, advisory: entry, installed: installed, remember: true)
                        next
                    end

                    if count == 0
                        puts SecurityText::Warning.colorize(Core::Colour::Default::SoftRed)
                        puts SecurityText::Rules % {review.policy, review.threshold}
                    end

                    count += 1
                    puts software.colouredFullVersionName
                    showAdvisory(entry: entry, status: SecurityText::Vulnerable)
                    if !parent.empty?
                        puts SecurityText::Required % parent
                    end
                end
            end

            if count == 0
                return
            end

            if review.policy == Core::Security::Assessment::Default::Strict
                raise ArgumentError.new(SecurityText::Refused)
            end

            if review.policy == Core::Security::Assessment::Default::Interactive
                if !STDIN.tty? || !STDOUT.tty?
                    raise ArgumentError.new(SecurityText::Refused)
                end

                Core::Notification.printQuestion(question: SecurityText::Question)
                if !getUserAgreement
                    raise ArgumentError.new(SecurityText::Refused)
                end

                puts SecurityText::Accepted
            end
        end

        private def showAdvisory(entry : Core::Security::Vulnerability, status : String)
            colour = status == SecurityText::Vulnerable ? Core::Colour::Default::SoftRed : Core::Colour::Default::Green
            puts SecurityText::Details % {entry.id.colorize(Core::Colour::Default::Purple), entry.severity, status.colorize(colour)}
            puts SecurityText::Cause % entry.title

            if !entry.description.empty?
                puts SecurityText::Cause % entry.description
            end

            if !entry.date.empty?
                puts SecurityText::Published % entry.date
            end

            if !entry.requiredPatches.empty?
                puts SecurityText::Patches % entry.requiredPatches.join(", ")
            end

            if !entry.score.empty?
                puts SecurityText::Score % entry.score
            end

            if !entry.fixedVersions.empty?
                puts SecurityText::Fixed % entry.fixedVersions.join(", ")
            end

            if !entry.referenceUrl.empty?
                puts SecurityText::Source % entry.referenceUrl
            end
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
                    if review.corrected(software: software, advisory: entry, installed: true)
                        corrected += 1
                    else
                        if exposed == before
                            puts software.colouredFullVersionName
                            affected += 1
                        end

                        exposed += 1
                        totals[entry.severity] += 1
                        showAdvisory(entry: entry, status: SecurityText::Vulnerable)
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

            matches.uniq { |entry| entry.fullVersionName }.each_with_index do |software, index|
                if index > 0
                    Core::Notification.separator
                end

                puts software.colouredFullVersionName
                entries = review.relevant(software: software)
                if entries.empty?
                    puts review.catalogue(software: software).empty? ? SecurityText::Missing : SecurityText::Empty
                end

                recorded = installed.any? { |item| item.fullVersionName == software.fullVersionName }
                entries.each do |entry|
                    status = SecurityText::Vulnerable
                    if review.corrected(software: software, advisory: entry, installed: recorded)
                        status = recorded ? SecurityText::Patched : SecurityText::Planned
                    end

                    showAdvisory(entry: entry, status: status)
                end
            end
        end

    end
end
