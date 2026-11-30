lib LibCrypto
    fun x509_store_ctx_get_error = X509_STORE_CTX_get_error(context : X509_STORE_CTX) : Int
    fun x509_verify_cert_error_string = X509_verify_cert_error_string(code : LibC::Long) : UInt8*
end
