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
                       ![Default::Binary, Default::Script, Default::ShellScript, Default::Setup].includes?(tool[Default::Kind]) ||
                       !(tool[Default::PhaseField].split - Default::Phases).empty?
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

            def self.guess(script : String, checksum : String) : String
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
                process = Process.new(command: Default::Timeout, args: Default::Isolation, shell: false, clear_env: true,
                                     env: Default::Environment, input: IO::Memory.new(script), error: Process::Redirect::Close, output: Process::Redirect::Pipe)

                begin
                    IO.copy(process.output, output, Default::OutputLimit.to_i64 + 1)
                ensure
                    process.output.close
                    status = process.wait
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
