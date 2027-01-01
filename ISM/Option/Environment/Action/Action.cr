module ISM

    module Option

        class Environment

            abstract class Action < CommandLine::Option

                protected def perform(&)
                    yield Ism.environmentPreferences
                rescue error : ArgumentError | IO::Error | ISM::Core::BuildEnvironment::Conflict
                    Core::Notification.error(message: error.message.to_s, error: nil)
                    Ism.exitProgram(code: Core::ExitCode::InvalidSetting)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def resolve(scope, preferences)
                    flags = Ism.effectiveBuildOptions
                    resolution = Registry::Resolution.new.resolve(providers: Ism.installedSoftwares, scope: scope,
                        preferences: preferences, root: Ism.hostSettings.targetPath, verify: false)
                    components = Ism.registry.environment(scope: scope, flags: flags)

                    components.each do |key, value|
                        unless resolution.values.has_key?(key)
                            resolution.values[key] = value
                            resolution.origins[key] = Ism.registry.environmentOwner(name: key) || Registry::Default::Component
                        end
                    end
                    resolution.paths.each do |path, provider|
                        key = Registry::Declaration::PathName
                        resolution.values[key] = [resolution.values[key]?, path].compact.join(':')
                        resolution.origins[key] = provider
                    end
                    resolution
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                protected def display(preferences, query)
                    found = false

                    Environment::Default::Scopes.each do |scope, title|
                        result = resolve(scope: scope, preferences: preferences)
                        shown = false

                        result.values.keys.sort.each do |name|
                            source = result.origins[name]
                            value = result.values[name]

                            if query && !{name, source, value}.any? { |item| item.downcase.includes?(query) }
                                next
                            end

                            unless shown
                                View.heading(text: title)
                                shown = true
                            end

                            found = true
                            View.field(label: name, value: value, colour: Paint::Green)
                            View.field(label: Environment::Default::Provider, value: source, colour: Paint::Lavender)

                            if preferences.has_key?(name)
                                View.field(label: Environment::Default::Origin, value: Environment::Default::User, colour: Paint::Amber)
                            end
                        end
                    end

                    if query
                        Ism.installedSoftwares.reject(&.passEnabled).each do |provider|
                            provider.providedEnvironment.each do |variable|
                                if variable.scope == Registry::Declaration::Dependency &&
                                   {variable.name, provider.fullVersionName}.any? { |item| item.downcase.includes?(query) }
                                    found = true
                                    View.heading(text: variable.scope.capitalize)
                                    View.field(label: variable.name, value: variable.expand(software: provider), colour: Paint::Green)
                                    Core::Interface.field(label: Environment::Default::Provider, value: Core::Interface.softwareLabel(software: provider))
                                end
                            end
                        end
                    end

                    unless found
                        puts Environment::Default::Missing
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                protected def modify(preferences, name, value)
                    desired = preferences.dup

                    if value
                        Registry.validate(name: name, value: value)
                        desired[name] = value
                    else
                        desired.delete(name)
                    end

                    if desired == preferences
                        puts Environment::Default::Unchanged
                        return
                    end

                    build = Registry::Default::Flags.includes?(name)
                    scope = build ? Registry::Default::Build : Registry::Declaration::System

                    previous = preferences[name]?

                    unless previous
                        begin
                            previous = resolve(scope: scope, preferences: preferences).values[name]?
                        rescue error : ArgumentError
                            unless error.message == Registry::Default::Conflict % name
                                raise error
                            end
                        end
                    end

                    following = resolve(scope: scope, preferences: desired).values[name]?
                    View.heading(text: Environment::Default::Change)
                    View.field(label: Environment::Default::Variable, value: name, colour: Paint::Lavender)
                    View.field(label: Environment::Default::Scope, value: scope, colour: Paint::Lavender)
                    View.field(label: Environment::Default::Previous, value: previous || Registry::Default::Empty, colour: build ? Paint::Flags : Paint::Amber)
                    View.field(label: Environment::Default::New, value: following || Registry::Default::Empty, colour: build ? Paint::Flags : Paint::Green)
                    View.field(label: Environment::Default::Origin, value: value ? Environment::Default::User : Environment::Default::Automatic, colour: Paint::Amber)
                    puts
                    Core::Notification.printQuestion(question: Environment::Default::Question, highlight: true)

                    accepted = Ism.getUserAgreement
                    puts

                    unless accepted
                        return
                    end

                    path = Registry.settingsPath(root: File.realpath(Ism.hostSettings.targetPath))
                    content = desired.keys.sort.map { |key| "#{key}=#{desired[key]}\n" }.join

                    unless build
                        Ism.refreshEnvironment(choices: desired)
                    end

                    begin
                        ISM::Component::Managed.atomic(path: path, content: content)
                    rescue failure
                        unless build
                            Ism.refreshEnvironment(choices: preferences)
                        end
                        ISM::Error.propagate(failure)
                    end
                    preferences.clear
                    preferences.merge!(desired)
                    puts Core::Interface.hint(text: build ? Environment::Default::Build : Environment::Default::Login)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end
        end
    end
end
