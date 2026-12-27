module ISM::Integrity
    alias ProfileDefaults = Core::Security::Policy::Default

    def self.profiles
        directory = ProfileDefaults::Directory

        Core::Security.runAsSuperUser(propagate: true) do
            if File.info?(directory, follow_symlinks: false)
                protectedDirectory(path: directory)

                Dir.children(directory).select(&.ends_with?(ProfileDefaults::Extension)).map do |file|
                    profileName(name: file.rchop(ProfileDefaults::Extension))
                end.sort
            else
                Array(String).new
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.profileName(name)
        unless ProfileDefaults::Name.matches?(name)
            raise ArgumentError.new(ProfileDefaults::Invalid)
        end

        name
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.profileFile(name, content : String? = nil, delete = false)
        directory = ProfileDefaults::Directory
        path = File.join(directory, profileName(name: name) + ProfileDefaults::Extension)

        Core::Security.runAsSuperUser(propagate: true) do
            protectedDirectory(path: directory, create: !!content)

            if entry = File.info?(path, follow_symlinks: false)
                unless entry.file? && entry.owner_id == "0" && entry.permissions.value & 0o022 == 0
                    raise IO::Error.new(Default::Unsafe % path)
                end
            elsif !content
                raise ArgumentError.new(ProfileDefaults::Missing)
            end

            if content
                atomic(path: path, data: content)
                content
            elsif delete
                File.delete(path)
                syncDirectory(directory: directory)
                String.new
            else
                read(path: path)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
