module ISM

    module CommandLine::Context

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
                           when "permissive" then Core::Colour::Default::Lavender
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

                puts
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
                Core::Interface.field(SecurityText::Date, entry.date, Core::Colour::Default::Lavender)
            end
            Core::Interface.field(SecurityText::Issue, entry.title)

            unless entry.requiredPatches.empty?
                Core::Interface.field(SecurityText::RequiredPatches, entry.requiredPatches.join(", "), Core::Colour::Default::Purple)
            end

            unless entry.fixedVersions.empty?
                branch = entry.history.family(version)
                fixes = entry.fixedVersions.select { |release| entry.history.family(release) == branch }

                if fixes.empty?
                    fixes = entry.fixedVersions
                end
                Core::Interface.field(SecurityText::Fix, fixes.join(", "), Core::Colour::Default::SoftwareVersion)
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
            puts
            Core::Display.field(label: Core::Interface::Default::Advisory, value: entry.id, colour: Core::Colour::Default::Purple)
            Core::Display.field(label: Core::Interface::Default::Status, value: status, colour: colour)
            Core::Display.field(label: Core::Interface::Default::Severity, value: entry.severity.capitalize, colour: severity)

            unless entry.score.empty?
                Core::Display.field(label: Core::Interface::Default::Score, value: entry.score, colour: Core::Colour::Default::Amber)
            end

            unless entry.fixedVersions.empty?
                Core::Display.field(label: Core::Interface::Default::Fix, value: entry.fixedVersions.join(", "), colour: Core::Colour::Default::SoftwareVersion)
            end

            unless entry.date.empty?
                Core::Display.field(label: Core::Interface::Default::Published, value: entry.date, colour: Core::Colour::Default::White)
            end

            unless entry.requiredPatches.empty?
                Core::Display.field(label: Core::Interface::Default::Patches, value: entry.requiredPatches.join(", "), colour: Core::Colour::Default::Green)
            end

            puts
            Core::Interface.paragraph(text: entry.title)

            unless entry.description.empty?
                Core::Interface.paragraph(text: entry.description)
            end

            unless entry.referenceUrl.empty?
                Core::Display.field(label: Core::Interface::Default::Reference, value: entry.referenceUrl, colour: Core::Colour::Default::Lavender)
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end
    end
end
