module ISM::Core::SystemCalls::Default

    Invalid = "Unknown native system call or catalogue entry"
    Conflict = "Different descriptions available. Specify one of %s followed by : and the call name"
    Missing = "No description available. Open a SystemCall catalogue for details."
    Kind = "SystemCall"
    Details = %w(CATEGORY ARGUMENTS EXAMPLES RELATED REFERENCES)
    NoData = "No usable signed command measurements"
    Unknown = "Unsupported or malformed measurement in %s"

end
