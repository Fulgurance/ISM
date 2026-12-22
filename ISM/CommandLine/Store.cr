class ISM::CommandLine
    # The command holds the exclusive installed-record lock throughout the edit.
    def saveConfigurationRecords(software, records)
        replaceInstalledFileList(software, records)
    rescue ismFailure
        ISM::Error.propagate(ismFailure)
    end
end
