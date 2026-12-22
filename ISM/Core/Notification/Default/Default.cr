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
    RebuildColour  = ISM::Core::Colour.selectColour(Colorize::ColorRGB.new(66, 210, 197), 80_u8, :cyan)
    OptionIndent   = "      "
    OptionOpen     = "{ "
    OptionClose    = " }"
    Positive       = "+"
    Negative       = "-"
    CleanupHeading = "System cleanup"
  end
end
