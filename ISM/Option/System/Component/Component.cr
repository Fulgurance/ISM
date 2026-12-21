module ISM::Option
  class System
    class Component < CommandLine::Option
      module Default
        Kind = "Component"
        Short = "-c"
        Name = "component"
        Description = "Inspect and configure system components."
        Usage = "ism component [name] [action]"
        Show = "show"
        ShowShort = "-sh"
        ShowDescription = "Show all components or inspect one by name."
        ShowUsage = "ism component [name] show"
        ListExample = "ism component show"
        ShowExample = "ism component Architecture show"
        Select = "select"
        SelectShort = "-se"
        SelectDescription = "Choose a provider or set a default value."
        SelectUsage = "ism component [name] select [value]"
        SelectExample = "ism component Architecture select X86"
        Activate = "activate"
        ActivateShort = "-ac"
        ActivateDescription = "Add a provider or an additional locale."
        ActivateUsage = "ism component [name] activate [value]"
        ActivateExample = "ism component FileSystem activate Btrfs-Progs"
        Deactivate = "deactivate"
        DeactivateShort = "-de"
        DeactivateDescription = "Remove a selection from the system plan."
        DeactivateUsage = "ism component [name] deactivate [value]"
        DeactivateExample = "ism component FileSystem deactivate Btrfs-Progs"
      end

      def initialize
        super(Component::Default::Short, Component::Default::Name, Component::Default::Description,
              [Show.new, Select.new, Activate.new, Deactivate.new] of CommandLine::Option,
              usage: Component::Default::Usage, examples: [Component::Default::ListExample, Component::Default::ShowExample])
      end

      class Show < CommandLine::Option
        def initialize
          super(Component::Default::ShowShort, Component::Default::Show, Component::Default::ShowDescription,
                usage: Component::Default::ShowUsage, examples: [Component::Default::ListExample, Component::Default::ShowExample],
                subjectFirst: true, optionalSubject: true)
        end

        def start
          if ARGV.size == 2
            Ism.registry.display(Component::Default::Kind)
          else
            Ism.registry.display(Component::Default::Kind, ARGV[1])
          end
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Select < CommandLine::Option
        def initialize
          super(Component::Default::SelectShort, Component::Default::Select, Component::Default::SelectDescription,
                usage: Component::Default::SelectUsage, examples: [Component::Default::SelectExample],
                minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display(Component::Default::Kind, ARGV[1], Component::Default::Select, ARGV[3])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Activate < CommandLine::Option
        def initialize
          super(Component::Default::ActivateShort, Component::Default::Activate, Component::Default::ActivateDescription,
                usage: Component::Default::ActivateUsage, examples: [Component::Default::ActivateExample],
                minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display(Component::Default::Kind, ARGV[1], Component::Default::Activate, ARGV[3])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Deactivate < CommandLine::Option
        def initialize
          super(Component::Default::DeactivateShort, Component::Default::Deactivate, Component::Default::DeactivateDescription,
                usage: Component::Default::DeactivateUsage, examples: [Component::Default::DeactivateExample],
                minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display(Component::Default::Kind, ARGV[1], Component::Default::Deactivate, ARGV[3])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end
    end

    class Implementation < CommandLine::Option
      module Default
        Kind = "Implementation"
        Short = "-i"
        Name = "implementation"
        Description = "Inspect capabilities and their providers."
        Usage = "ism implementation [name] [action]"
        Show = "show"
        ShowShort = "-sh"
        ShowDescription = "Show all implementations or inspect one by name."
        ShowUsage = "ism implementation [name] show"
        ListExample = "ism implementation show"
        ShowExample = "ism implementation Argp show"
      end

      def initialize
        super(Implementation::Default::Short, Implementation::Default::Name, Implementation::Default::Description,
              [Show.new] of CommandLine::Option,
              usage: Implementation::Default::Usage, examples: [Implementation::Default::ListExample, Implementation::Default::ShowExample])
      end

      class Show < CommandLine::Option
        def initialize
          super(Implementation::Default::ShowShort, Implementation::Default::Show, Implementation::Default::ShowDescription,
                usage: Implementation::Default::ShowUsage, examples: [Implementation::Default::ListExample, Implementation::Default::ShowExample],
                subjectFirst: true, optionalSubject: true)
        end

        def start
          if ARGV.size == 2
            Ism.registry.display(Implementation::Default::Kind)
          else
            Ism.registry.display(Implementation::Default::Kind, ARGV[1])
          end
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end
    end
  end
end
