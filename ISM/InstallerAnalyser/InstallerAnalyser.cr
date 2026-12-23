module ISM
  # This checks the source structure. It cannot authorise the behaviour of build tools.
  class InstallerAnalyser < Crystal::Visitor

    @helpers = Set(String).new
    @constants = Set(String).new
    @phase = String.new
    @hook = false

    def initialize(@software : String, @path : String)
    end

    private def deny(node, operation, reason = Default::InvalidNode, advice = Default::Advice) : NoReturn
      position = node.location
      source = Default::Format % {@path, position.try(&.line_number) || 1, position.try(&.column_number) || 1}
      raise Rejected.new(@software, source, operation, reason, advice)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def entries(body)
      if body.is_a?(Crystal::Expressions)
        return body.expressions
      end
      [body] of Crystal::ASTNode
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.analyse(software, path, lines, generated = false)
      if lines.sum(0_i64) { |line| line.bytesize.to_i64 + 1 } > Default::SourceLimit
        raise Rejected.new(software, path, Default::InvalidFile, Default::InvalidParse)
      end

      root = Crystal::Parser.parse(lines.join('\n'))
      if !generated && root.is_a?(Crystal::ClassDef) && Default::LanguagePackages.includes?(root.superclass.to_s)
        raise Rejected.new(software, path, root.superclass.to_s, Default::InvalidClass)
      end

      new(software, path).validate(root)
      root
    rescue error : Rejected
      ISM::Error.propagate(error)
    rescue error
      raise Rejected.new(software, path, error.message.to_s, Default::InvalidParse)
    end

    def validate(root)
      unless root.is_a?(Crystal::ClassDef) && root.name.to_s == Default::Target && Default::Parents.includes?(root.superclass.to_s) && !root.struct? && !root.abstract? && !root.type_vars
        deny(root, root.class.name, Default::InvalidClass)
      end

      if Default::LanguagePackages.includes?(root.superclass.to_s) && !root.body.is_a?(Crystal::Nop)
        deny(root, root.superclass.to_s, Default::InvalidClass)
      end

      methods = [] of Crystal::Def
      names = Set(String).new

      entries(root.body).each do |node|
        case node
        when Crystal::Def
          unless names.add?(node.name) && !node.receiver && !node.abstract? && !node.macro_def? && !node.block_arg && !node.double_splat && !node.splat_index && !node.free_vars && !node.return_type
            deny(node, node.name, Default::InvalidHook)
          end

          if node.name.matches?(Default::Helper)
            @helpers.add(node.name)
          elsif !Default::Hooks.includes?(node.name) || !node.args.empty?
            deny(node, node.name, Default::InvalidHook)
          end
          methods << node
        when Crystal::ModuleDef
          unless node.name.to_s == Default::Constants && !node.type_vars && names.add?(Default::Constants)
            deny(node, node.name.to_s)
          end
          entries(node.body).each do |entry|
            unless entry.is_a?(Crystal::Assign) && entry.target.is_a?(Crystal::Path) && entry.target.to_s.matches?(Default::ConstantsPattern)
              deny(entry, entry.class.name)
            end
            @constants.add(Default::Constants + "::" + entry.target.to_s)
            entry.value.accept(self)
          end
        when Crystal::Nop
        else
          deny(node, node.class.name)
        end
      end

      methods.each do |method|
        @phase = method.name
        @hook = Default::Hooks.includes?(method.name)

        method.args.each { |arg| arg.accept(self) }
        method.body.accept(self)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def visit(node : Crystal::Path)
      unless @constants.includes?(node.to_s)
        deny(node, node.to_s, Default::InvalidState)
      end
      false
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def visit(node : Crystal::InstanceVar)
      unless Default::Variables.includes?(node.name)
        deny(node, node.name, Default::InvalidState)
      end
      false
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def visit(node : Crystal::Call)
      receiver = node.obj
      name = node.name
      operation = name
      allowed = false

      if node.global? || node.block_arg
        deny(node, name, Default::InvalidCall)
      end

      case receiver
      when Nil
        if Default::Build.includes?(name) && !Default::PhaseCommands[@phase]?.try(&.includes?(name))
          deny(node, name, Default::PhaseDenied)
        end

        if (Default::API.includes?(name) || Default::Restricted.includes?(name)) && !node.args.empty?
          deny(node, name, Default::NamedOnly)
        end

        allowed = Default::API.includes?(name) || (Default::Restricted.includes?(name) && Default::Exceptions.includes?("#{@software}/#{@phase}/#{name}")) || @helpers.includes?(name) || (@hook && name == Default::ParentCall && node.args.empty? && !node.named_args && !node.block)
      when Crystal::Path
        operation = receiver.to_s + "." + name

        if operation == Default::Propagate && node.args.size == 1 && node.args.first.is_a?(Crystal::Var) && !node.block && !node.named_args
          return false
        end

        allowed = (@constants.includes?(receiver.to_s) && Default::Values.includes?(name)) || (receiver.to_s == Default::StringType && name == Default::StringNew && node.args.empty? && !node.named_args && !node.block)
      when Crystal::InstanceVar
        if receiver.name == Default::Info
          allowed = name == Default::Version && node.args.empty? && !node.block && !node.named_args
        else
          receiver.accept(self)
          allowed = Default::Values.includes?(name)
        end
      else
        receiver.accept(self)
        allowed = Default::Values.includes?(name)
      end

      unless allowed
        advice = Default::Advice

        if operation == Default::Tool && node.args.first?.as?(Crystal::StringLiteral).try(&.value) == Default::Make
          advice = Default::MakeAdvice
        end
        deny(node, operation, Default::InvalidCall, advice)
      end
      node.args.each { |arg| arg.accept(self) }
      node.named_args.try(&.each { |arg| arg.accept(self) })
      node.block.try(&.accept(self))
      false
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def visit(node : Crystal::Assign)
      unless node.target.is_a?(Crystal::Var) || node.target.is_a?(Crystal::InstanceVar)
        deny(node, node.target.to_s, Default::InvalidState)
      end
      true
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def visit(node : Crystal::ASTNode)
      case node
      when Crystal::Var
        if node.name == Default::Self
          deny(node, node.name)
        end
      when Crystal::Expressions, Crystal::Nop, Crystal::Arg, Crystal::NamedArgument,
           Crystal::StringLiteral, Crystal::StringInterpolation, Crystal::SymbolLiteral,
           Crystal::NumberLiteral, Crystal::BoolLiteral, Crystal::NilLiteral, Crystal::CharLiteral,
           Crystal::ArrayLiteral, Crystal::HashLiteral, Crystal::TupleLiteral, Crystal::RangeLiteral,
           Crystal::If, Crystal::Unless, Crystal::While, Crystal::Until, Crystal::Case, Crystal::When,
           Crystal::Not, Crystal::Or, Crystal::And, Crystal::Block, Crystal::Return, Crystal::Next,
           Crystal::Break, Crystal::OpAssign, Crystal::RegexLiteral, Crystal::ExceptionHandler, Crystal::Rescue
      else
        deny(node, node.class.name)
      end
      true
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
