module ISM

    class CommandLine

        class KernelReplacementSettings

            include ISM::Core::Data::Exportable

            getter replacements = Hash(String, Hash(String, String)).new

            def self.load(path : String) : KernelReplacementSettings
                if File.exists?(path)
                    return readData(path)
                end
                return new
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Update one kernel and architecture without losing choices from other scopes.
            def self.merge(path : String, scope : String, changes : Hash(String, String))
                Dir.mkdir_p(File.dirname(path))
                File.open("#{path}.lock", "a") do |lock|
                    lock.flock_exclusive
                    settings = load(path: path)
                    current = settings.replacements[scope] ||= Hash(String, String).new
                    current.merge!(changes)
                    Core::OperationGuard.publishConfiguration(path: path, configuration: settings)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
