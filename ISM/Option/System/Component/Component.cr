module ISM::Option
  class System
    class Component < CommandLine::Option
      def initialize
        super("-c", "component", "Inspect system components.", [List.new, Show.new, Select.new, Activate.new, Deactivate.new] of CommandLine::Option,
          usage: "ism component [name] [action]", examples: ["ism component show"])
      end

      class List < CommandLine::Option
        def initialize
          super("-sh", "show", "Show component information or selection.",
            usage: "ism component show", examples: ["ism component show"], minimumArguments: 0, subjectFirst: false)
        end

        def start
          Ism.registry.display("Component")
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Show < CommandLine::Option
        def initialize
          super("-sh", "show", "Show component information or selection.",
            usage: "ism component [name] show", examples: ["ism component [name] show"], minimumArguments: 1, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[1])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Select < CommandLine::Option
        def initialize
          super("-se", "select", "Select component information or selection.",
            usage: "ism component [name] select [software]", examples: ["ism component [name] select [software]"], minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[1], "select", ARGV[3])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Activate < CommandLine::Option
        def initialize
          super("-ac", "activate", "Activate component information or selection.",
            usage: "ism component [name] activate [software]", examples: ["ism component [name] activate [software]"], minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[1], "activate", ARGV[3])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Deactivate < CommandLine::Option
        def initialize
          super("-de", "deactivate", "Deactivate component information or selection.",
            usage: "ism component [name] deactivate [software]", examples: ["ism component [name] deactivate [software]"], minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[1], "deactivate", ARGV[3])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end
    end

    class Implementation < CommandLine::Option
      def initialize
        super("-i", "implementation", "Inspect system implementations.", [List.new, Show.new] of CommandLine::Option,
          usage: "ism implementation [name] [action]", examples: ["ism implementation show"])
      end

      class List < CommandLine::Option
        def initialize
          super("-sh", "show", "Show implementation information or selection.",
            usage: "ism implementation show", examples: ["ism implementation show"], minimumArguments: 0, subjectFirst: false)
        end

        def start
          Ism.registry.display("Implementation")
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end

      class Show < CommandLine::Option
        def initialize
          super("-sh", "show", "Show implementation information or selection.",
            usage: "ism implementation [name] show", examples: ["ism implementation [name] show"], minimumArguments: 1, subjectFirst: true)
        end

        def start
          Ism.registry.display("Implementation", ARGV[1])
        rescue ismFailure
          ISM::Error.propagate(ismFailure)
        end
      end
    end
  end
end
