module ISM::Storage::Recovery

    alias D = Default

    private def self.symbol(library, name)
        function = LibC.dlsym(library, name)

        if function.null?
            raise IO::Error.new(D::KeyFailure)
        end

        function
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.credential(password : Core::Memory::Secret, data : Bytes, opening : Bool)
        library = LibC.dlopen(D::Library, LibC::RTLD_NOW)

        if library.null?
            raise IO::Error.new(D::Dependency)
        end

        init = Proc(Int32).new(symbol(library: library, name: "sodium_init"), Pointer(Void).null)
        derive = Proc(UInt8*, UInt64, UInt8*, UInt64, UInt8*, UInt64, LibC::SizeT, Int32, Int32).new(symbol(library: library, name: "crypto_pwhash"), Pointer(Void).null)
        method = opening ? "crypto_secretbox_open_easy" : "crypto_secretbox_easy"
        box = Proc(UInt8*, UInt8*, UInt64, UInt8*, UInt8*, Int32).new(symbol(library: library, name: method), Pointer(Void).null)
        expected = opening ? D::Salt + D::Nonce + D::Tag + D::Key : D::Key

        unless data.size == expected && password.size >= D::Minimum && init.call >= 0
            raise IO::Error.new(D::KeyFailure)
        end

        salt = opening ? data[0, D::Salt] : Random::Secure.random_bytes(D::Salt)
        nonce = opening ? data[D::Salt, D::Nonce] : Random::Secure.random_bytes(D::Nonce)
        protectedKey = Core::Memory::Secret.new(size: D::Key)

        protectedKey.access(write: true) do |key|
            password.access do |material|
                unless derive.call(key.to_unsafe, key.size.to_u64, material.to_unsafe, material.size.to_u64, salt.to_unsafe, D::Passes, D::Memory, D::Argon) == 0
                    raise IO::Error.new(D::KeyFailure)
                end
            end
        end

        password.close

        if opening
            cipher = data[D::Salt + D::Nonce..]
            output = Core::Memory::Secret.new(size: D::Key)

            protectedKey.access do |key|
                output.access(write: true) do |plain|
                    unless box.call(plain.to_unsafe, cipher.to_unsafe, cipher.size.to_u64, nonce.to_unsafe, key.to_unsafe) == 0
                        raise IO::Error.new(D::KeyFailure)
                    end
                end
            end

            output
        else
            result = Bytes.new(expected + D::Tag + D::Nonce + D::Salt)

            result[0, D::Salt].copy_from(salt)
            result[D::Salt, D::Nonce].copy_from(nonce)

            protectedKey.access do |key|
                unless box.call(result[D::Salt + D::Nonce..].to_unsafe, data.to_unsafe, data.size.to_u64, nonce.to_unsafe, key.to_unsafe) == 0
                    raise IO::Error.new(D::KeyFailure)
                end
            end

            result
        end
    rescue failure
        output.try(&.close)
        ISM::Error.propagate(failure)
    ensure
        password.close
        protectedKey.try(&.close)

        if library && !library.null?
            LibC.dlclose(library)
        end
    end
end
