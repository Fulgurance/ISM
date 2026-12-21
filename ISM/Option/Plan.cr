module ISM::Option
  class Plan < CommandLine::Option
    module Default
      Heading = "System plan"
      RebuildTitle = "Rebuild software"
      UsageLabel = "Usage"
      ShortcutLabel = "Shortcut"
      ExampleLabel = "Example"
      Short              = "-pl"
      Name               = "plan"
      Description        = "Review and apply changes to your system."
      Usage              = "ism plan [command]"
      ShowUsage          = "ism plan show"
      ResolveUsage       = "ism plan resolve"
      ShowShort          = "-s"
      ShowName           = "show"
      ShowDescription    = "Compare selected and applied components."
      ResolveShort       = "-r"
      ResolveName        = "resolve"
      ResolveDescription = "Apply the selected configuration."
      UpdateShort        = "-u"
      UpdateName         = "update"
      UpdateDescription  = "Apply changes and update installed software."
      UpdateUsage        = "ism plan update"
      RebuildShort       = "-r"
      RebuildName        = "rebuild"
      RebuildDescription = "Rebuild installed software without changing explicit requests."
      RebuildUsage       = "ism software rebuild [name] ..."
      RebuildExample     = "ism software rebuild Firefox"
    end

    def initialize
      super(Plan::Default::Short, Plan::Default::Name, Plan::Default::Description,
        [Show.new, Resolve.new, Update.new, Software::Clean.new] of CommandLine::Option,
        usage: Plan::Default::Usage, examples: [Plan::Default::ShowUsage, Plan::Default::ResolveUsage])
    end

    def showHelp
      Core::Interface.menu(Plan::Default::Heading, @description, @options, @examples)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    class Show < CommandLine::Option
      def initialize
        super(Plan::Default::ShowShort, Plan::Default::ShowName, Plan::Default::ShowDescription, usage: Plan::Default::ShowUsage, examples: [Plan::Default::ShowUsage])
      end

      def start
        Ism.showPlan
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end

    class Resolve < CommandLine::Option
      def initialize
        super(Plan::Default::ResolveShort, Plan::Default::ResolveName, Plan::Default::ResolveDescription, usage: Plan::Default::ResolveUsage, examples: [Plan::Default::ResolveUsage])
      end

      def start
        Ism.resolvePlan(false)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end

    class Update < CommandLine::Option
      def initialize
        super(Plan::Default::UpdateShort, Plan::Default::UpdateName, Plan::Default::UpdateDescription, usage: Plan::Default::UpdateUsage, examples: [Plan::Default::UpdateUsage])
      end

      def start
        Ism.resolvePlan(true)
      rescue ismFailure
        ISM::Error.propagate(ismFailure)
      end
    end
  end

  class Software::Rebuild < Software::Install
    def initialize
      super(Plan::Default::RebuildShort, Plan::Default::RebuildName, Plan::Default::RebuildDescription,
        Plan::Default::RebuildUsage, [Plan::Default::RebuildExample])
    end

    def showHelp
      Core::Interface.title(Plan::Default::RebuildTitle)
      puts "\n    #{@description}\n\n"
      Core::Interface.field(Plan::Default::UsageLabel,@usage.delete("[]"))
      Core::Interface.field(Plan::Default::ShortcutLabel,@shortText,Core::Colour::Default::Amber)
      puts
      Core::Interface.field(Plan::Default::ExampleLabel,@examples.first)
      puts
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def start
      install(temporary: false, withoutCheckpoint: true)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
