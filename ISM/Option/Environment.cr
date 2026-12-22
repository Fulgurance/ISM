module ISM::Option
    class Environment < CommandLine::Option
        alias Registry = ISM::Core::Environment
        alias View = ISM::Core::Display
        alias Paint = ISM::Core::Colour::Default

        module Default
            Short = "-e"
            Name = "environment"
            Description = "Inspect environment providers and manage administrator preferences."
            Usage = "ism environment [command]"
            Heading = "Environment"
            Show = "show"
            Search = "search"
            Set = "set"
            Reset = "reset"
            Commands = {
                {"-s", Show, "Show system and build variables.", "ism environment show", 0},
                {"-se", Search, "Find variables and providers.", "ism environment search [query]", 1},
                {"-set", Set, "Set a permitted value.", "ism environment set [variable] [value]", 2},
                {"-r", Reset, "Restore automatic selection.", "ism environment reset [variable]", 1},
            }
            Example = "ism environment search java"
            Change = "Environment modification"
            Variable = "Variable"
            Provider = "Provider"
            Scope = "Scope"
            Origin = "Origin"
            User = "Administrator"
            Automatic = "Automatic"
            Previous = "Previous"
            New = "New"
            Question = "Apply this modification?"
            Unchanged = "No changes needed"
            Missing = "No matching environment variables"
            Login = "Changes apply to new login sessions"
            Build = "Run ism plan resolve to review affected builds"
            Scopes = {Registry::Declaration::System => "System environment", Registry::Default::Build => "Build environment"}
        end

        def initialize
            options = Environment::Default::Commands.map do |item|
                Action.new(short: item[0], name: item[1], description: item[2], usage: item[3], count: item[4]).as(CommandLine::Option)
            end.to_a
            super(Default::Short, Default::Name, Default::Description, options, usage: Default::Usage, examples: [Default::Example])
        end

        def showHelp
            Core::Interface.menu(Default::Heading, @description, @options, @examples)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        class Action < CommandLine::Option
            def initialize(short, name, description, usage, count)
                super(short, name, description, usage: usage, minimumArguments: count, examples: [usage])
            end

            def start
                preferences = Ism.environmentPreferences

                case @longText
                when Environment::Default::Show
                    display(preferences: preferences, query: nil)
                when Environment::Default::Search
                    display(preferences: preferences, query: ARGV[2].downcase)
                else
                    modify(preferences: preferences, name: ARGV[2], value: ARGV[3]?)
                end
            rescue error : ArgumentError | IO::Error | ISM::Core::BuildEnvironment::Conflict
                Core::Notification.error(message: error.message.to_s, error: nil)
                Ism.exitProgram(code: Core::ExitCode::InvalidSetting)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def resolve(scope, preferences)
                flags = Ism.effectiveBuildOptions
                resolution = Registry::Resolution.new.resolve(providers: Ism.installedSoftwares, scope: scope,
                    preferences: preferences, root: Ism.settings.rootPath, verify: false)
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

            private def display(preferences, query)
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
                                View.field(label: Environment::Default::Provider, value: provider.fullVersionName, colour: Paint::Lavender)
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

            private def modify(preferences, name, value)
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
                View.field(label: Environment::Default::Previous, value: previous || Registry::Default::Empty, colour: Paint::Amber)
                View.field(label: Environment::Default::New, value: following || Registry::Default::Empty, colour: Paint::Green)
                View.field(label: Environment::Default::Origin, value: value ? Environment::Default::User : Environment::Default::Automatic, colour: Paint::Amber)
                puts
                Core::Notification.printQuestion(question: Environment::Default::Question, highlight: true)

                accepted = Ism.getUserAgreement
                puts

                unless accepted
                    return
                end

                path = Registry.settingsPath(root: File.realpath(Ism.settings.rootPath))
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
                puts(build ? Environment::Default::Build : Environment::Default::Login)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
