module ISM::Integrity

    alias RecoveryDefaults = ISM::Storage::Recovery::Default

    def self.recoveryDirectory(path, create = false)
        protectedDirectory(path: path, create: create)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.recoveryWrite(path, content)
        if content.bytesize > RecoveryDefaults::Maximum
            raise IO::Error.new(RecoveryDefaults::Changed)
        end

        atomic(path: path, data: content)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.recoveryRead(path)
        info = File.info(path: path, follow_symlinks: false)

        unless info.file? && info.owner_id == "0" && info.permissions.value == 0o600 && info.size.in?(1..RecoveryDefaults::Maximum)
            raise IO::Error.new(RecoveryDefaults::Changed)
        end

        read(path: path)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.recoveryKey(directory, imported : ISM::Core::Memory::Secret? = nil)
        if !File.info?(path: directory, follow_symlinks: false)
            if imported
                protectedDirectory(path: directory, create: true)
                imported.access { |material| atomic(path: File.join(directory, Default::Key), data: material) }
                atomic(path: File.join(directory, Default::Public), data: Signing.publicKey(seed: imported, retain: true).hexstring)
            else
                createIdentity(directory: directory)
            end

            syncDirectory(directory: File.dirname(directory))
        end

        protectedDirectory(path: directory)
        bytes = seed(directory: directory)

        unless Signing.publicKey(seed: bytes, retain: true).hexstring == recoveryRead(path: File.join(directory, Default::Public))
            raise IO::Error.new(RecoveryDefaults::Changed)
        end

        bytes
    rescue failure
        bytes.try(&.close)
        ISM::Error.propagate(failure)
    end
end
