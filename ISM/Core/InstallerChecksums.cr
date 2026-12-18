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
                    @safe = false unless Default::State.includes?(node.name)
                    false
                end

                def visit(node : Crystal::Call)
                    @safe = false if Default::Unsafe.includes?(node.name)
                    true
                end

                def visit(node : Crystal::ASTNode)
                    true
                end
            end

            # Parse once in the parent. Never include the Crystal parser in generated tasks.
            def self.calculate(lines : Array(String)) : Hash(String, String)
                result = Hash(String, String).new
                root = Crystal::Parser.parse(lines.join('\n'))
                return result unless root.is_a?(Crystal::ClassDef)
                return result unless root.superclass.to_s == "ISM::Software"
                body = root.body
                methods = body.is_a?(Crystal::Expressions) ? body.expressions : [body]
                shared = lines.dup
                check = StateCheck.new
                methods.each do |node|
                    return Hash(String, String).new unless node.is_a?(Crystal::Def)
                    name = node.name
                    return Hash(String, String).new if result.has_key?(name) || node.receiver || name == "check" || name == "initialize"
                    first = node.location.not_nil!.line_number - 1
                    last = node.end_location.not_nil!.line_number - 1
                    source = lines[first..last].join('\n')
                    result[name] = Digest::SHA512.hexdigest(source)
                    if Default::Late.includes?(name)
                        return Hash(String, String).new unless lines[first].strip == "def #{name}" && lines[last].strip == "end"
                        (first..last).each { |index| shared[index] = "" }
                    else
                        node.accept(check)
                    end
                end
                return Hash(String, String).new unless result.has_key?("build")
                early = shared.reject(&.empty?).join('\n')
                return Hash(String, String).new unless check.safe
                result["shared"] = Digest::SHA512.hexdigest(early)
                result
            rescue
                Hash(String, String).new
            end
        end
    end
end
