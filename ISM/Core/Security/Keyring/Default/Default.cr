module ISM
    module Core
        module Security
            class Keyring
                module Default

                    ExpectedAPublicKeyDataFileAtText = "Expected a public key INF file at %s"
                    RemotePublicKeyDataSource = "the remote INF"
                    MissingOrInvalidInText = "Missing or invalid %s in %s"
                    ExpectedAnHttpOrHttpsPublicKeyUrlText = "Expected an HTTP or HTTPS public key URL without credentials in %s"
                    PublicKeyDataImportFailedWithHttpText = "Public key INF import failed with HTTP %s."
                    CouldNotFollowThePublicKeyDataRedirectText = "Could not follow the public key INF redirect."
                    AnHttpsPublicKeyImportCannotRedirectToText = "An HTTPS public key import cannot redirect to an insecure URL."
                    ExpectedAnHttpOrHttpsImportUrlWithoutText = "Expected an HTTP or HTTPS import URL without credentials."
                    PublicKeyDataExceedsTheImportSizeLimitText = "Public key INF exceeds the import size limit."
                    PublicKeyIsNotAcceptedReviewAndUseText = "Public key %s is not accepted. Review %s and use %s security keyring add <PublicKey.inf>."

                    PublicKeysSection = "PUBLIC_KEYS"
                    ImportUrlPattern = /\Ahttps?:\/\//i
                    ImportSizeLimit = 64 * 1024
                    ImportRedirectLimit = 5
                    ImportTimeout = 10.seconds

                end
            end
        end
    end
end
