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
                TargetClass = /^\s*class\s+Target\s*<\s*(?:::)?ISM::([A-Z]\w*(?:::[A-Z]\w*)*)\s*(?:#.*)?$/

            end
        end
    end
end
