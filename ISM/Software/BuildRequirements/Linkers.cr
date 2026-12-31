module ISM::Software::BuildRequirements

    # A newly declared linker preference only affects subsequent compilations.
    def self.changedResources(current, installed) : Bool
        if current.resources == installed.resources
            return false
        end

        if installed.resources.has_key?(D::Section) || !current.resources.has_key?(D::Section)
            return true
        end

        rules = parse(software: current)

        if rules.any? { |rule| (rule.keys & D::Limits) != [D::Linkers] }
            return true
        end

        current.resources.reject(D::Section) != installed.resources
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.provider(driver : String) : String
        names = Ism.registry.candidates(key: D::Key).select do |item|
            item.declarations(section: D::Providers)[D::Component][D::Driver] == driver && !Ism.blocked?(software: item)
        end.map(&.fullName).uniq

        unless names.size == 1
            raise ArgumentError.new(D::InvalidProvider % driver)
        end

        names.first
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.preferred : String
        Ism.registry.validate(key: D::Key)

        selected = Ism.registry.choices(key: D::Key).first?

        unless selected
            return D::Reference
        end

        drivers = Ism.registry.candidates(key: D::Key).select { |item| item.fullName == selected }.map do |item|
            item.declarations(section: D::Providers)[D::Component][D::Driver]
        end.uniq

        unless drivers.size == 1 && provider(driver: drivers.first) == selected
            raise ArgumentError.new(D::InvalidProvider % selected)
        end

        drivers.first
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.linkers(software, recommended = false) : Hash(String, String)
        result = Hash(String, String).new

        rules = parse(software: software).select(&.has_key?(D::Linkers))

        if rules.empty?
            return result
        end

        preference = recommended ? D::Reference : preferred

        LocalTools::Default::Phases.each do |phase|
            restrictions = active(software: software, phase: phase, rules: rules).compact_map { |rule| rule[D::Linkers]? }

            if restrictions.empty?
                next
            end

            allowed = restrictions.reduce(D::Drivers.keys) { |pool, value| pool & list(value: value) }

            if allowed.empty?
                raise ArgumentError.new(D::Conflict % {software.fullVersionName, phase})
            end

            if software.passEnabled
                unless allowed.includes?(D::Reference)
                    raise ArgumentError.new(D::Conflict % {software.fullVersionName, phase})
                end

                result[phase] = D::Reference
            else
                result[phase] = allowed.includes?(preference) ? preference : allowed.first
            end
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.verify(driver : String)
        name = provider(driver: driver)
        installed = Ism.installedSoftwares.reverse_each.find { |item| item.fullName == name && !item.passEnabled }

        unless installed && installed.declarations(section: D::Providers)[D::Component]?.try(&.[D::Driver]?) == driver
            raise ArgumentError.new(D::IncorrectProvider % name)
        end

        directory = D::Directory % driver.downcase

        unless Dir.children(File.join(Ism.hostSettings.targetPath, directory)) == [D::Alias]
            raise ArgumentError.new(D::InvalidDirectory % directory)
        end

        Core::BuildEnvironment.verifyLinker(provider: installed, path: File.join(directory, D::Alias))
        Core::BuildEnvironment.verifyLinker(provider: installed, path: File.join(D::Bin, D::Drivers[driver]))
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.applyLinker(settings, flags : String, driver : String)
        executable = File.join(D::Bin, D::Drivers[driver])

        if D::Override.matches?(flags) || (settings.has_key?(D::Program) && settings[D::Program] != executable)
            raise ArgumentError.new(D::OverrideError)
        end

        settings[D::Program] = executable
        flag = driver == D::Reference ? D::ReferenceFlag : D::Search % driver.downcase
        settings[D::Flags] = [flags, flag].join(" ").strip
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.linkerIdentity(software)
        selection = linkers(software: software)
        records = selection.values.uniq.map do |driver|
            name = provider(driver: driver)
            item = Ism.installedSoftwares.reverse_each.find { |entry| entry.fullName == name && !entry.passEnabled }

            if !item && (software.passEnabled || name == software.fullName)
                next {driver, name, software.getEnabledPass}
            end

            unless item
                raise ArgumentError.new(D::Missing % name)
            end

            {driver, item.fullVersionName, InstallationCheckpoint.digest(path: item.installedFilePath)}
        end

        {selection, records}
    rescue failure
        ISM::Error.propagate(failure)
    end

end
