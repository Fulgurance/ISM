module ISM::Integrity

    def self.workspaceSignature(message : String, signature : String? = nil)
        Core::Security.runAsSuperUser(propagate: true) do
            directory = File.join("/", Default::State, "checkpoints")

            if signature
                protectedDirectory(path: directory)
                key = read(path: File.join(directory, Default::Public))

                unless Signing.valid?(publicKey: key.hexbytes, message: message, signature: signature)
                    raise IO::Error.new(Software::InstallationCheckpoint::Default::Invalid)
                end

                signature
            else
                unless File.info?(directory, follow_symlinks: false)
                    createIdentity(directory: directory)
                end

                protectedDirectory(path: directory)
                Signing.sign(seed: seed(directory: directory), message: message)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
