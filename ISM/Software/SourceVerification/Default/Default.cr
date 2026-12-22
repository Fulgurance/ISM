module ISM
    class Software
        module SourceVerification
            module Default
                Hunk = /\A@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/
                Header = "+++ "
                Block = "@@"
                Context = ' '
                Addition = '+'
                Removal = '-'
                Newline = 10_u8
                Flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                Invalid = "Cannot verify corrected source for patch %s"
                Unsafe = "Cannot read a regular source file within the workspace at %s"
                Limit = 128 * 1024 * 1024
            end
        end
    end
end
