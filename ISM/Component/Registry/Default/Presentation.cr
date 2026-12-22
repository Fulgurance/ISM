module ISM::Component
  class Registry
    module Default
      Search             = "search"
      Unknown            = "Unknown %s %s"
      UnknownValue       = "Unknown selection %s. Use ism component %s search with a keyword."
      Unsupported        = "Search is available for Language and Timezone."
      EmptyQuery         = "Enter a search term."
      Languages          = {"pt" => "Portuguese"}
      Regions            = {"United Kingdom" => "UK", "United States" => "US", "Hong Kong SAR China" => "Hong Kong"}
      WordBreak          = /[^\p{L}\p{N}]+/
      SelectAction       = "select (-sel)"
      MultiAction        = "activate (-a)   deactivate (-d)"
      Overview           = "System components"
      Features           = "Implementations"
      ComponentColumns   = {"Component", "Selected", "Other providers"}
      Providers          = "Providers"
      Details            = "Show details"
      Examples           = {"Component" => "ism component FileSystem show", "Implementation" => "ism implementation Argp show"}
      DefaultChoice      = "Default"
      Additional         = "Additional"
      Encoding           = "Encoding"
      Selected           = "Selected"
      Choices            = "Other choices"
      ActionsLabel       = "Actions"
      Unchanged          = "No changes needed"
      AlreadyOff         = "Already inactive"
      AlreadyOn          = "Already active"
      Activated          = "Activated"
      Deactivated        = "Deactivated"
      Also               = "Also selected"
      AlsoActive         = "Also active"
      Matches            = "matches"
      SelectedSuffix     = " (selected)"
      Choose             = "Select"
      SelectCommand      = "ism component %s select %s"
      SearchCommand      = "ism component %s search %s"
      ChoiceRequired     = "%s selection required"
      MissingReason      = "Choose a value for %s before resolving the plan."
      ArchitectureReason = "Choose a processor architecture before resolving the plan."
      Suggestions        = {"Language" => "english", "Timezone" => "europe"}
      NoSelection        = "Not selected"
    end
  end
end
