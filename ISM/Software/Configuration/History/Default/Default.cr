class ISM::Software::Configuration
    module History
        module Default
            All = "all"
            Empty = "No configuration changes awaiting review"
            NoHistory = "No recorded configuration changes"
            Review = "Review configuration"
            Question = "Mark the displayed changes as reviewed?"
            Choices = "y/N"
            Unchanged = "Reviewed    Configuration unchanged"
            Pending = "Pending"
            Reviewed = "Reviewed"
            Choice = "Administrator preference preserved"
            Awaiting = "Awaiting review"
            Path = "File"
            Section = "Section"
            Keyword = "Setting"
            Version = "Version"
            Operation = "Change"
            Date = "Recorded"
            Before = "Previous"
            After = "New"
            AllHint = "    Run ism software %s showconfigurationhistory all"
            HistoryHint = "    Run ism software showconfigurationhistory all"
            Widths = {23, 20, 16, 10}
            Arrow = " → "
            ChangedHint = "Review does not change this setting or its update policy"
        end
    end
end
