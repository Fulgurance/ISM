module ISM
    class Software
        class Information
            ShellRegistryPath = "etc/shells"
            ResourceSections = {BuildRequirements::Default::Section, Mirror::Default::Section, Integrity::Default::ResourceSection, Configuration::Lifecycle::Default::Files, Default::LanguageSection, LocalTools::Default::Arguments, LocalTools::Default::Section, "LOCALEGENERATOR", "STRIPPING", "GROUPS", "USERS", "SHELLS", "LOGINDENIALPROGRAMS", "COMPONENTS", "PROVIDES", Storage::Default::Section, "COLLECTCOMPONENTS", "SERVICES", "NOTICES", "BOOTSTRAP", "SERVICEMANAGER", "CATALOGUES", "PORTCOMMIT"}
            getter resources = Hash(String, Array(String)).new
            getter accounts = Array(AccountPlan).new
            getter shells = Array(String).new
            getter loginDenialPrograms = Array(String).new

            def notifyRegistration(index, limit)
                if @accounts.empty?
                    Ism.updateInstallationTerminalTitle(index, limit, port, name, version, action: "Register software")
                    Core::Notification.accountAction(index, limit, "Register software", fullVersionName)
                else
                    @accounts.each do |account|
                        action = account.user ? "Create system user" : "Create system group"
                        Ism.updateInstallationTerminalTitle(index, limit, port, name, version, action: action)
                        Core::Notification.accountAction(index, limit, action, account.name)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def declarativeRecipe?
                @shells.empty? && @loginDenialPrograms.empty? &&
                    (!@accounts.empty? || !@dependencies.empty? || @options.any? { |o| !o.declaredDependencies.empty? })
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def languageClass : String?
                if lines = @resources[Default::LanguageSection]?
                    if lines.size != 1 || !Default::Languages.includes?(lines.first.strip) || File.info?(requireFilePath, follow_symlinks: false)
                        raise ArgumentError.new(Default::InvalidLanguage)
                    end

                    return Default::LanguageClass % lines.first.strip
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def languageInstaller : Array(String)?
                if language = languageClass
                    return (Default::Template % language).lines
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def declarative?
                if languageClass
                    return false
                end

                info = File.info?(requireFilePath, follow_symlinks: false)

                if info && info.file?
                    return false
                end
                if info || !declarativeRecipe?
                    raise ArgumentError.new("Missing or unsafe installer for #{fullVersionName}")
                end
                true
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.validateProgram(path : String)
                unless path.matches?(/\A\/[a-zA-Z0-9_.+\/-]+\z/) && File.expand_path(path, "/") == path
                    raise ArgumentError.new("Invalid program path #{path.inspect}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def resources=(sections : Hash(String, Array(String)))
                LocalTools.validate(sections)
                accounts = Array(AccountPlan).new

                sections.each do |section, lines|
                    if lines.empty?
                        raise ArgumentError.new("Empty #{section}")
                    end
                    unless section == "GROUPS" || section == "USERS"
                        next
                    end

                    user = section == "USERS"
                    allowed = user ? AccountPlan::Default::UserFields : AccountPlan::Default::GroupFields

                    entries = Array(Hash(String, String)).new
                    list = false

                    lines.each do |line|
                        if list && line.starts_with?("        ")
                            item = line[8..]

                            unless AccountPlan::Default::Name.matches?(item)
                                raise ArgumentError.new("Invalid group")
                            end

                            entries.last["SupplementaryGroups"] += ",#{item}"
                            next
                        end

                        match = /\A    ([a-z][A-Za-z]*):(?: ([^:\x00-\x1f\x7f]+))?\z/.match(line)

                        unless match
                            raise ArgumentError.new("Invalid #{section} field")
                        end

                        key = "#{match[1][0].upcase}#{match[1][1..]}"

                        if key == "Name"
                            entries << Hash(String, String).new
                        end

                        list = key == "SupplementaryGroups"

                        if entries.empty? || !allowed.includes?(key) || entries.last.has_key?(key) || list == !!match[2]?
                            raise ArgumentError.new("Unexpected #{section} field #{key}")
                        end

                        entries.last[key] = match[2]? || ""
                    end
                    entries.each do |fields|
                        if groups = fields["SupplementaryGroups"]?
                            if groups.empty?
                                raise ArgumentError.new("Empty supplementary groups")
                            end

                            fields["SupplementaryGroups"] = groups.lchop(',')
                        end

                        account = AccountPlan.new(user, fields)

                        if accounts.any? { |other| other.user == user && (other.name == account.name || other.id == account.id) }
                            raise ArgumentError.new("Duplicate identity in #{section}")
                        end
                        accounts << account
                    end
                end

                @accounts = accounts.sort_by { |account| account.user ? 1 : 0 }

                @shells = programs(sections["SHELLS"]?)
                @loginDenialPrograms = programs(sections["LOGINDENIALPROGRAMS"]?)

                unless (@shells & @loginDenialPrograms).empty?
                    raise ArgumentError.new("Conflicting shell declarations")
                end

                @resources = sections
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def programs(lines : Array(String)?)
                paths = Array(String).new

                lines.try &.each do |line|
                    path = line.strip
                    Information.validateProgram(path)
                    if line != "    #{path}" || paths.includes?(path)
                        raise ArgumentError.new("Invalid shell declaration")
                    end
                    paths << path
                end
                paths
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
