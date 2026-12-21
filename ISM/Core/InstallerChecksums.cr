module ISM
    module Core
        module InstallerChecksums
            module Default
                Late = Software::InstallationCheckpoint::Default::LateSteps
                State = %w(@information @buildDirectory @buildDirectoryNames @mainSourceDirectoryName)
                Unsafe = Late + %w(recordHandleChroot recordCrossToolchainAsFullyBuilt allowFileReplacement declareDefaultSymlink allowInstalledSymlinkReplacement)
            end

            private class StateCheck < Crystal::Visitor
                getter safe = true

                def visit(node : Crystal::InstanceVar)
                    unless Default::State.includes?(node.name)
                        @safe = false
                    end
                    false
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def visit(node : Crystal::Call)
                    if Default::Unsafe.includes?(node.name)
                        @safe = false
                    end
                    true
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def visit(node : Crystal::ASTNode)
                    true
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end
            end

            # Parse once in the parent. Never include the Crystal parser in generated tasks.
            def self.calculate(lines : Array(String)) : Hash(String, String)
                result = Hash(String, String).new
                root = Crystal::Parser.parse(lines.join('\n'))

                unless root.is_a?(Crystal::ClassDef)
                    return result
                end
                unless root.superclass.to_s == "ISM::Software"
                    return result
                end
                body = root.body
                methods = body.is_a?(Crystal::Expressions) ? body.expressions : [body]
                shared = lines.dup
                check = StateCheck.new

                methods.each do |node|
                    unless node.is_a?(Crystal::Def)
                        return Hash(String, String).new
                    end
                    name = node.name

                    if result.has_key?(name) || node.receiver || name == "check" || name == "initialize"
                        return Hash(String, String).new
                    end
                    first = node.location.not_nil!.line_number - 1
                    last = node.end_location.not_nil!.line_number - 1
                    source = lines[first..last].join('\n')
                    result[name] = Digest::SHA512.hexdigest(source)

                    if Default::Late.includes?(name)
                        unless lines[first].strip == "def #{name}" && lines[last].strip == "end"
                            return Hash(String, String).new
                        end
                        (first..last).each { |index| shared[index] = "" }
                    else
                        node.accept(check)
                    end
                end
                unless result.has_key?("build")
                    return Hash(String, String).new
                end
                early = shared.reject(&.empty?).join('\n')

                unless check.safe
                    return Hash(String, String).new
                end
                result["shared"] = Digest::SHA512.hexdigest(early)
                result
            rescue
                Hash(String, String).new
            end
        end
    end
end
