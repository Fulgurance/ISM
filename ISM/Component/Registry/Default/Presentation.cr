module ISM::Component
  class Registry
    module Default
      Show               = "show"
      Search             = "search"
      Unknown            = "Unknown %s %s"
      UnknownValue       = "Unknown selection %s. Use ism component %s search with a keyword."
      Unsupported        = "Search is available for Language and Timezone."
      EmptyQuery         = "Enter a search term."
      Languages          = {"pt" => "Portuguese"}
      Regions            = {"United Kingdom" => "UK", "United States" => "US", "Hong Kong SAR China" => "Hong Kong"}
      WordBreak          = /[^\p{L}\p{N}]+/
      DefaultActions     = "enable (-e)   disable (-d)   setDefault (-sd)"
      MultiAction        = "enable (-e)   disable (-d)"
      Overview           = "System components"
      Features           = "Implementations"
      ComponentColumns   = {"Component", "Selected", "Other providers"}
      Providers          = "Providers"
      Details            = "Show details"
      Examples           = {"Component" => "ism component FileSystem show", "Implementation" => "ism implementation Argp show"}
      Previous           = "Previous"
      DefaultChoice      = "Default"
      Additional         = "Additional"
      Encoding           = "Encoding"
      Selected           = "Selected"
      Choices            = "Other choices"
      ActionsLabel       = "Actions"
      Unchanged          = "No changes needed"
      AlreadyOff         = "Already disabled"
      AlreadyOn          = "Already enabled"
      Enabled          = "Enabled"
      Disabled        = "Disabled"
      Also               = "Also selected"
      AlsoActive         = "Also enabled"
      ZoneColumns        = 3
      ZoneHeading        = ISM::Core::Colour::Default::Purple
      ZoneExample        = "Example"
      ZoneExampleWidth   = 12
      ZoneCommand        = "ism component timezone setdefault %s"
      ZoneStandalone     = "Other"
      ZoneTitle          = "  /  "
      ZoneCountGap       = "   "
      Match              = "match"
      Matches            = "matches"
      SelectedSuffix     = " (selected)"
      Choose             = "Enable"
      EnableCommand      = "ism component %s enable %s"
      SearchCommand      = "ism component %s search %s"
      ChoiceRequired     = "%s selection required"
      MissingReason      = "Choose a value for %s before resolving the plan."
      ArchitectureReason = "Choose a processor architecture before resolving the plan."
      Suggestions        = {"Language" => "english", "Timezone" => "europe"}
      NoSelection        = "Not selected"
    end
  end
end
