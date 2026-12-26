module ISM::Option
    class Security
        class Verify < CommandLine::Option
            def initialize
                super(Default::ShortText, Default::LongText, Default::Description,
                      usage: Default::Usage, examples: Default::Examples, multiple: true)
            end

            def start
                targets = ARGV.size == 2 ? Ism.installedSoftwares : Ism.installedTargets(names: ARGV[2..])
                complete = Ism.completedInstalledSoftwares.map(&.fullVersionName).to_set
                failed = 0

                Core::Display.heading(text: Integrity::Default::Title)

                if targets.empty?
                    puts "    #{Integrity::Default::NoRecords}"
                    return
                end

                targets.each do |software|
                    issues = Integrity.differences(software: software)

                    unless complete.includes?(software.fullVersionName)
                        issues << Integrity::Default::Unfinished
                    end

                    if issues.empty?
                        next
                    end

                    failed += 1

                    Core::Notification::CatalogueDisplay.title(software: software)

                    issues.each do |problem|
                        puts "    #{Core::Display.safe(text: problem).colorize(Core::Colour::Default::SoftRed)}"
                    end
                end

                colour = failed.zero? ? Core::Colour::Default::Green : Core::Colour::Default::SoftRed
                result = Integrity::Default::Summary % {targets.size - failed, failed}

                puts "    #{result.colorize(colour)}"

                unless failed.zero?
                    Ism.exitProgram(code: Core::ExitCode::AuditFailure)
                end
            rescue exception : ArgumentError
                Core::Notification.error(message: exception.message.to_s, error: nil)
                Ism.exitProgram(code: Core::ExitCode::AuditFailure)
            rescue failure
                ISM::Error.report(failure)
            end
        end
    end
end
