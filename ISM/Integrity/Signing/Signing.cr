module ISM::Integrity::Signing

    # Keep private key bytes out of command lines, log streams and child environments.
    private def self.withKey(data : Bytes, privateKey : Bool, &)
        unless data.size == Default::SeedBytes
            raise IO::Error.new(Default::Secret)
        end

        key = privateKey ? LibCrypto.ismPrivateKey(nil, Default::Algorithm, nil, data, data.size) :
                           LibCrypto.ismPublicKey(nil, Default::Algorithm, nil, data, data.size)

        if key.null?
            raise IO::Error.new(Default::Crypto)
        end

        yield key
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if key
            LibCrypto.ismRelease(key)
        end
    end

    def self.publicKey(seed : ISM::Core::Memory::Secret, retain = false)
        seed.access { |bytes| publicKey(seed: bytes) }
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        unless retain
            seed.close
        end
    end

    def self.sign(seed : ISM::Core::Memory::Secret, message : String)
        seed.access { |bytes| sign(seed: bytes, message: message) }
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        seed.close
    end

    private def self.publicKey(seed : Bytes)
        withKey(data: seed, privateKey: true) do |key|
            result = Bytes.new(Default::SeedBytes)
            size = LibC::SizeT.new(result.size)

            unless LibCrypto.ismExport(key, result, pointerof(size)) == 1 && size == result.size
                raise IO::Error.new(Default::Crypto)
            end

            result
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def self.sign(seed : Bytes, message : String)
        ctx = LibCrypto.evp_md_ctx_new

        if ctx.null?
            raise IO::Error.new(Default::Crypto)
        end

        withKey(data: seed, privateKey: true) do |key|
            output = Bytes.new(Default::SignatureBytes)
            size = LibC::SizeT.new(output.size)

            unless LibCrypto.ismSignInit(ctx, nil, nil, nil, key) == 1 &&
                   LibCrypto.ismSign(ctx, output, pointerof(size), message, message.bytesize) == 1 && size == output.size
                raise IO::Error.new(Default::Crypto)
            end

            output.hexstring
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if ctx
            LibCrypto.evp_md_ctx_free(ctx)
        end
    end

    def self.valid?(publicKey : Bytes, message : String, signature : String)
        unless signature.bytesize == Default::SignatureBytes * 2
            return false
        end

        bytes = signature.hexbytes
        ctx = LibCrypto.evp_md_ctx_new

        if ctx.null?
            raise IO::Error.new(Default::Crypto)
        end

        withKey(data: publicKey, privateKey: false) do |key|
            LibCrypto.ismVerifyInit(ctx, nil, nil, nil, key) == 1 &&
                LibCrypto.ismVerify(ctx, bytes, bytes.size, message, message.bytesize) == 1
        end
    rescue failure
        ISM::Error.propagate(failure)
    ensure
        if ctx
            LibCrypto.evp_md_ctx_free(ctx)
        end
    end
end
