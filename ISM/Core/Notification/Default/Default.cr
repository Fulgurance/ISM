module ISM::Core::Notification
  module Default
    PlanHeading    = "Installation plan"
    SummaryHeading = "Installation summary"
    RequestedLabel = "Requested"
    ComponentLabel = "Component"
    TotalLabel     = "Total"
    OneStep        = "installation step"
    Steps          = "installation steps"
    StatusGroups   = {"Install" => {:new, :additionalVersion}, "Build passes" => {:buildingPhase}, "Rebuild" => {:rebuild, :codependency, :optionUpdate}, "Update" => {:update}, "Downgrade" => {:downgrade}}
    BuildMarker    = "●"
    SimpleMarker   = "*"
    RebuildColour  = ISM::Core::Colour::Default::Lavender
    OptionIndent   = "      "
    OptionOpen     = "{ "
    OptionClose    = " }"
    Positive       = "+"
    Negative       = "-"
    CleanupHeading = "System cleanup"
  end
end
