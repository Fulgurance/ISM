module ISM::Integrity

    alias Catalogue = ISM::CommandLine::CatalogueData::Default

    private def self.catalogueDirectory
        File.join("/", Default::State, Catalogue::Directory)
    rescue failure
        ISM::Error.propagate(failure)
    end

    # The privileged side only opens fixed host paths. Never sign a provider-supplied path.
    def self.readCatalogue(target : String)
        Core::Security.runAsSuperUser(propagate: true) do
            directory = catalogueDirectory
            path = File.join(directory, Digest::SHA512.hexdigest(target) + Catalogue::Filename)

            if File.info?(directory, follow_symlinks: false)
                protectedDirectory(path: directory)

                if info = File.info?(path, follow_symlinks: false)
                    unless info.file? && info.owner_id == "0" && info.permissions.value == 0o600 && info.size <= Catalogue::Limit
                        raise IO::Error.new(Catalogue::Invalid)
                    end

                    {read(path: path), read(path: File.join(directory, Default::Public))}
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.publishCatalogue(target : String, body : String, previous : String?)
        directory = catalogueDirectory
        identity = Digest::SHA512.hexdigest(target)
        path = File.join(directory, identity + Catalogue::Filename)
        message = Catalogue::Domain + identity + Digest::SHA512.hexdigest(body)

        Core::Security.runAsSuperUser(propagate: true) do
            unless File.info?(directory, follow_symlinks: false)
                createIdentity(directory: directory)
            end

            protectedDirectory(path: directory)
            current = readCatalogue(target: target)

            unless current.try { |pair| Digest::SHA512.hexdigest(pair[0]) } == previous
                raise IO::Error.new(Catalogue::Changed)
            end

            signature = Signing.sign(seed: seed(directory: directory), message: message)
            publicKey = read(path: File.join(directory, Default::Public))

            unless Signing.valid?(publicKey: publicKey.hexbytes, message: message, signature: signature)
                raise IO::Error.new(Catalogue::Invalid)
            end

            atomic(path: path, data: signature + body)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
