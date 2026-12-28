module ISM::Core::SystemCalls::Default

    Invalid = "Unknown native system call or catalogue entry"
    Conflict = "Different descriptions available. Specify one of %s followed by : and the call name"
    Missing = "No description available. Open a SystemCall catalogue for details."
    Kind = "SystemCall"
    Details = %w(CATEGORY ARGUMENTS EXAMPLES RELATED REFERENCES)
    Summary = /\A(PREPARE|CONFIGURE|BUILD|PREPAREINSTALLATION)\.([A-Za-z][\w+.-]*(?::[\w+.-]*:(?:Normal|Pass[1-9]\d*))?)\.(bpf|strace)\z/
    NoData = "Expected PHASE.Command.bpf or PHASE.Command.strace summaries"
    Unknown = "Unsupported or malformed measurement in %s"

end
