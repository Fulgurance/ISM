module ISM
    class Software
        module LocalTools

            alias Tool = Hash(String, String)

            def self.safeRelative(path : String) : Bool
                return Default::Relative.matches?(path) && !path.starts_with?('-') &&
                       path.split(PatchInformation::Default::Separator).none? do |part|
                           part == PatchInformation::Default::Current || part == PatchInformation::Default::Parent
                       end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.parse(lines : Array(String)?) : Hash(String, Tool)
                tools = Hash(String, Tool).new

                if !lines
                    return tools
                end

                current = Tool.new
                commands = false

                lines.each do |line|
                    if commands && (command = Default::Command.match(line))
                        current[Default::CommandField] += " " + command[1]
                        next
                    end

                    fields = Default::Item.match(line)

                    if !fields || !Default::Fields.includes?(fields[1])
                        raise ArgumentError.new(Default::Invalid)
                    end

                    key = fields[1]
                    value = fields[2]? || String.new
                    commands = key == Default::CommandField

                    if key == Default::Name
                        if tools.has_key?(value) || !PatchInformation::Default::Identifier.matches?(value)
                            raise ArgumentError.new(Default::Invalid)
                        end

                        current = Tool.new
                        tools[value] = current
                    end

                    if tools.empty? || current.has_key?(key) || (value.empty? && !commands)
                        raise ArgumentError.new(Default::Invalid)
                    end

                    current[key] = value
                end

                tools.each_value do |tool|
                    if !Default::Required.all? { |field| tool.has_key?(field) } ||
                       !Default::Relative.matches?(tool[Default::PathField]) ||
                       tool[Default::PathField].split('/').any? { |part| part == "." || part == ".." } ||
                       ![Default::Source, Default::Build].includes?(tool[Default::Location]) ||
                       ![Default::Binary, Default::Script, Default::ShellScript].includes?(tool[Default::Kind]) ||
                       !(BuildRequirements.list(value: tool[Default::PhaseField]) - Default::Phases).empty?
                        raise ArgumentError.new(Default::Invalid)
                    end

                    if tool.has_key?(Default::Interpreter) && (tool[Default::Kind] != Default::Script || tool[Default::Interpreter] != Default::Python)
                        raise ArgumentError.new(Default::Invalid)
                    end

                    if tool.has_key?(Default::CommandField) || tool.has_key?(Default::BuildPhase)
                        list = tool[Default::CommandField]?.try(&.split)

                        if !list || list.empty? || !(list - Default::Commands).empty? ||
                           !Default::Phases.includes?(tool[Default::BuildPhase]?)
                            raise ArgumentError.new(Default::Invalid)
                        end
                    end

                    if tool[Default::Name] == Default::Guess
                        if tool[Default::Location] != Default::Source || tool[Default::Kind] != Default::Script ||
                           tool[Default::PhaseField] != Default::Configure || File.basename(tool[Default::PathField]) != Default::GuessFile ||
                           !tool[Default::Checksum]?.try { |checksum| PatchInformation::Default::DigestPattern.matches?(checksum) }
                            raise ArgumentError.new(Default::Invalid)
                        end
                    end
                end

                return tools
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.validate(sections : Hash(String, Array(String)))
                tools = parse(sections[Default::Section]?)

                if lines = sections[Default::Arguments]?
                    lines.each_slice(3) do |entry|
                        if entry.size != 3 || !entry[0].starts_with?(Default::ToolField) ||
                           !entry[1].starts_with?(Default::SequenceField) || !entry[2].starts_with?(Default::PhasesField)
                            raise ArgumentError.new(Default::InvalidRule)
                        end

                        tool = tools[entry[0].lchop(Default::ToolField)]?
                        phases = BuildRequirements.list(value: entry[2].lchop(Default::PhasesField))
                        sequence = entry[1].lchop(Default::SequenceField)

                        if !tool || sequence.empty? || Default::ChoiceIndex.matches?(sequence) || phases.empty? || !(phases - BuildRequirements.list(value: tool[Default::PhaseField])).empty? ||
                           !sequence.scan(Default::Placeholder).all? { |match| Default::Variables.includes?(match[1]) }
                            raise ArgumentError.new(Default::InvalidRule)
                        end
                    end
                end

                if language = sections[Information::Default::LanguageSection]?
                    if language.size != 1 || !Information::Default::Languages.includes?(language.first.strip) || !tools.empty?
                        raise ArgumentError.new(Information::Default::InvalidLanguage)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.sequences(sections : Hash(String, Array(String)), name : String, phase : String)
                result = Array(String).new

                if lines = sections[Default::Arguments]?
                    lines.each_slice(3) do |entry|
                        if entry[0] == Default::ToolField + name && BuildRequirements.list(value: entry[2].lchop(Default::PhasesField)).includes?(phase)
                            result << entry[1].lchop(Default::SequenceField)
                        end
                    end
                end

                return result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Each choice advances only matching argument positions. No provider regex is evaluated.
            def self.matchArguments(template : String, values : Array(String)) : Bool
                choices = Array(Array(String)).new
                encoded = template.gsub(Default::Choice) do |_, match|
                    choices << match[1].split(Default::Separator)
                    Default::Marker % choices.size
                end
                positions = Set{0}

                Process.parse_arguments(encoded).each do |word|
                    variants = [word]

                    if match = Default::ChoiceIndex.match(word)
                        variants = choices[match[1].to_i - 1].map { |choice| word.sub(match[0], choice) }
                    end

                    following = Set(Int32).new

                    variants.each do |variant|
                        tokens = variant == word ? [word] : variant.split

                        positions.each do |offset|
                            if values[offset, tokens.size] == tokens
                                following << offset + tokens.size
                            end
                        end
                    end

                    positions = following

                    if positions.empty?
                        return false
                    end
                end

                return positions.includes?(values.size)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.guess(script : String, checksum : String, grants : String, key : String) : String
                if Digest::SHA512.hexdigest(script) != checksum.downcase
                    raise ArgumentError.new(Default::Changed)
                end

                [Default::Timeout, Default::Isolator].each do |program|
                    if !File::Info.executable?(program)
                        raise IO::Error.new(Default::Missing % program)
                    end
                end

                if LibC.geteuid == 0
                    raise IO::Error.new(Default::Failure)
                end

                output = IO::Memory.new
                ISM::Log.event(kind: ISM::Log::Default::Command, status: ISM::Log::Default::Started, detail: ISM::Log::Default::Guess)

                arguments = Default::Isolation[0...-3]
                filter = nil

                begin
                    if Ism.buildSettings.systemCallFiltering != Core::Security::Policy::Default::Off
                        calls = Core::CallFilter.authorised(grants: grants, key: key)
                        filter = Core::CallFilter.attach(arguments: arguments, calls: calls)
                    end

                    arguments.concat(Default::Isolation.last(3))
                    process = ISM::Core::Operation.launch(command: Default::Timeout, args: arguments, shell: false, clear_env: true,
                                          env: Default::Environment, input: IO::Memory.new(script), error: Process::Redirect::Close, output: Process::Redirect::Pipe)
                ensure
                    filter.try(&.close)
                end

                begin
                    IO.copy(process.output, output, Default::OutputLimit.to_i64 + 1)
                ensure
                    process.output.close
                    status = process.wait

                    ISM::Log.event(kind: ISM::Log::Default::Command, status: status.success? ? ISM::Log::Default::Completed : ISM::Log::Default::Failed, detail: ISM::Log::Default::Guess)
                end

                triplet = output.to_s.chomp

                if !status.success? || output.size > Default::OutputLimit || !Default::Triplet.matches?(triplet)
                    raise IO::Error.new(Default::Failure)
                end

                return triplet
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
