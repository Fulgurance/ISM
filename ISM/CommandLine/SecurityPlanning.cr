module ISM

    class CommandLine

        def beginSecurityPlanning
            @planningSoftware = true
            @securityAssessment = nil
            @securityVersions.clear
            if @hostSettings.vulnerabilityChecks == Core::Security::Policy::Default::Off
                return
            end

            review = Core::Security::Assessment.new(settings: @hostSettings)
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
                (consumer.installedChoiceDependencies + consumer.buildDependencies).each do |dependency|
                    installedRemovalMatches(dependency: dependency, inventory: planned).each do |provider|
                        parents[provider.hiddenName] ||= consumer.colouredFullVersionName
                    end
                end
            end

            subjects = plan.map { |entry| {entry, false, parents.fetch(entry.hiddenName, "")} }

            seen = plan.map { |entry| entry.hiddenName }.to_set
            index = 0

            while index < subjects.size
                software, installedSubject, _ = subjects[index]
                index += 1
                requirements = software.installedChoiceDependencies

                unless installedSubject
                    requirements.concat(software.buildDependencies)
                end

                requirements.each do |dependency|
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

            unless review.unavailable.empty?
                message = Core::Security::Policy::Default::NoAdvisories % review.unavailable.size

                puts
                puts message.colorize(Core::Colour::Default::Amber)
            end

            unless warned
                return
            end

            confirmSecurityRisk(review: review, refusal: SecurityText::Refused)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Audit uses recorded patches, even when the currently available recipe has changed.
        def auditSecurity
            Core::Display.heading(text: Core::Interface::Default::Audit)
            review = Core::Security::Assessment.new(settings: @hostSettings)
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
                            puts
                            Core::Notification::CatalogueDisplay.title(software: software)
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

            Core::Interface.field(label: Core::Interface::Default::Checked, value: installed.size, colour: Core::Colour::Default::White)
            Core::Interface.field(label: Core::Interface::Default::Affected, value: affected, colour: Core::Colour::Default::Amber)
            Core::Interface.field(label: Core::Interface::Default::Exposed, value: exposed, colour: Core::Colour::Default::SoftRed)
            Core::Interface.field(label: Core::Interface::Default::Corrected, value: corrected, colour: Core::Colour::Default::Green)
            Core::Interface.field(label: Core::Interface::Default::Missing, value: missing, colour: Core::Colour::Default::White)
            levels = Core::Security::Vulnerability::Default::Levels.reverse
            levels << Core::Security::Vulnerability::Default::Unknown
            levels.each do |level|
                if totals[level] > 0
                    Core::Interface.field(label: level.capitalize, value: totals[level], colour: severityColour(level))
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        # Show every matching installed release plus the versions still in the port.
        def showVulnerabilities(request : String)
            Core::Interface.title(label: Core::Interface::Default::Vulnerabilities)
            review = Core::Security::Assessment.new(settings: @hostSettings)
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
                Core::Notification::CatalogueDisplay.title(software: software)
                entries = review.relevant(software: software)

                if entries.empty?
                    selection = SecurityText::Empty

                    if review.catalogue(software: software).empty?
                        selection = SecurityText::Missing
                    end

                    Core::Interface.emptyMessage(text: selection)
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
