module ISM

    class Software

        class Accounts

            module Default

                UserDatabase = "passwd"
                ShadowDatabase = "shadow"
                Locked = /\A[!*]/
                GroupDatabase = "group"
                UserAdd = "useradd"
                UserDel = "userdel"
                GroupAdd = "groupadd"
                GroupDel = "groupdel"
                InvalidAccount = "Invalid account name or identifier for %s."
                InvalidDatabase = "Cannot verify the target account database at %s."
                Conflict = "The requested identity conflicts with the target account database for %s."
                Failure = "Could not complete %s for %s."
                InvalidOptions = "Conflicting account options for %s."
                InvalidName = /[:\x00-\x1f\x7f,\/]/
                InvalidField = /[:\x00\r\n]/
                InvalidArgument = /[\x00\r\n]/
                InvalidId = UInt32::MAX
                ToolDirectories = {"/usr/sbin", "/usr/bin"}

            end
        end
    end
end
