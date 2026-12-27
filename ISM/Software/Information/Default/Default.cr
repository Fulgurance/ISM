module ISM

    class Software

        class Information

            module Default

                FileLoadProcessSyntaxErrorText1 = "Syntax error while loading "
                FileLoadProcessSyntaxErrorText2 = " at line "
                ArchiveExtensionName = ".tar.xz"
                ArchiveSha512ExtensionName = ".sha512"
                ArchiveSignatureExtensionName = ".sig"
                KernelSourcesSoftwareClassName = "KernelSourcesSoftware"
                LanguageSection = "LANGUAGEPACKAGE"
                Languages = %w(Python Perl PipBootstrap)
                LanguageClass = "LanguagePackage::%s"
                Template = "class Target < ISM::%s\n\nend"
                InvalidLanguage = "Expected one supported language package without a custom installer"
                TargetClass = /^\s*class\s+Target\s*<\s*(?:::)?ISM::([A-Z]\w*(?:::[A-Z]\w*)*)\s*(?:#.*)?$/

            end
        end
    end
end
