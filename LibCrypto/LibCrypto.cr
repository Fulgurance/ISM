lib LibCrypto
    fun x509_store_ctx_get_error = X509_STORE_CTX_get_error(context : X509_STORE_CTX) : Int
    fun x509_verify_cert_error_string = X509_verify_cert_error_string(code : LibC::Long) : UInt8*
end

lib LibCrypto
    fun ismPrivateKey = EVP_PKEY_new_raw_private_key_ex(ctx : Void*, type : UInt8*, properties : UInt8*, data : UInt8*, size : LibC::SizeT) : Void*
    fun ismPublicKey = EVP_PKEY_new_raw_public_key_ex(ctx : Void*, type : UInt8*, properties : UInt8*, data : UInt8*, size : LibC::SizeT) : Void*
    fun ismExport = EVP_PKEY_get_raw_public_key(key : Void*, data : UInt8*, size : LibC::SizeT*) : Int32
    fun ismRelease = EVP_PKEY_free(key : Void*)
    fun ismSignInit = EVP_DigestSignInit(ctx : EVP_MD_CTX, outKey : Void*, digest : Void*, engine : Void*, key : Void*) : Int32
    fun ismSign = EVP_DigestSign(ctx : EVP_MD_CTX, signature : UInt8*, size : LibC::SizeT*, data : UInt8*, length : LibC::SizeT) : Int32
    fun ismVerifyInit = EVP_DigestVerifyInit(ctx : EVP_MD_CTX, outKey : Void*, digest : Void*, engine : Void*, key : Void*) : Int32
    fun ismVerify = EVP_DigestVerify(ctx : EVP_MD_CTX, signature : UInt8*, size : LibC::SizeT, data : UInt8*, length : LibC::SizeT) : Int32
end
