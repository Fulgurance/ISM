module ISM::Option
  class System
    class Component < CommandLine::Option
      def initialize
        super("-c", "component", "Inspect system components.", [List.new, Show.new, Select.new, Activate.new, Deactivate.new] of CommandLine::Option,
          usage: "ism system component [name] [action]", examples: ["ism system component show"])
      end

      class List < CommandLine::Option
        def initialize
          super("-sh", "show", "Show component information or selection.",
            usage: "ism system component show", examples: ["ism system component show"], minimumArguments: 0, subjectFirst: false)
        end

        def start
          Ism.registry.display("Component")
        end
      end

      class Show < CommandLine::Option
        def initialize
          super("-sh", "show", "Show component information or selection.",
            usage: "ism system component [name] show", examples: ["ism system component [name] show"], minimumArguments: 1, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[2])
        end
      end

      class Select < CommandLine::Option
        def initialize
          super("-se", "select", "Select component information or selection.",
            usage: "ism system component [name] select [software]", examples: ["ism system component [name] select [software]"], minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[2], "select", ARGV[4])
        end
      end

      class Activate < CommandLine::Option
        def initialize
          super("-ac", "activate", "Activate component information or selection.",
            usage: "ism system component [name] activate [software]", examples: ["ism system component [name] activate [software]"], minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[2], "activate", ARGV[4])
        end
      end

      class Deactivate < CommandLine::Option
        def initialize
          super("-de", "deactivate", "Deactivate component information or selection.",
            usage: "ism system component [name] deactivate [software]", examples: ["ism system component [name] deactivate [software]"], minimumArguments: 2, subjectFirst: true)
        end

        def start
          Ism.registry.display("Component", ARGV[2], "deactivate", ARGV[4])
        end
      end
    end

    class Implementation < CommandLine::Option
      def initialize
        super("-i", "implementation", "Inspect system implementations.", [List.new, Show.new] of CommandLine::Option,
          usage: "ism system implementation [name] [action]", examples: ["ism system implementation show"])
      end

      class List < CommandLine::Option
        def initialize
          super("-sh", "show", "Show implementation information or selection.",
            usage: "ism system implementation show", examples: ["ism system implementation show"], minimumArguments: 0, subjectFirst: false)
        end

        def start
          Ism.registry.display("Implementation")
        end
      end

      class Show < CommandLine::Option
        def initialize
          super("-sh", "show", "Show implementation information or selection.",
            usage: "ism system implementation [name] show", examples: ["ism system implementation [name] show"], minimumArguments: 1, subjectFirst: true)
        end

        def start
          Ism.registry.display("Implementation", ARGV[2])
        end
      end
    end
  end
end
