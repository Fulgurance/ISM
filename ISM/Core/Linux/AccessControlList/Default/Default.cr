module ISM::Core::Linux::AccessControlList::Default

    Library = "libacl.so.1"
    DirectoryDefault = 0x4000
    Failure = "Cannot apply access control list to %s"
end
