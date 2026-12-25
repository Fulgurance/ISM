module ISM
  module Component
    class Registry
      module Default
        ComponentKind = "Component"
        Automatic = "automatic"
        SelectionField = "SELECTION"
        MaximumField = "MAXIMUM"
        SingleMaximum = "1"
        SetDefault = "setDefault"
        Enable = "enable"
        Disable = "disable"
        DefaultField = "DEFAULT"
        NoDefault = "%s has no separate default."
        EnableFirst = "Enable %s before making it the default."
        ChangeDefault = "Set another default for %s before disabling this one."
        MinimumReason = "%s requires at least %s enabled value(s)."
        MaximumReason = "%s allows at most %s. Disable another choice first."
        AutomaticActions = "managed automatically"
        AutomaticReason = "ISM manages %s automatically."
        NoPorts = "No ports are open or available. Use ism port open to add a port."
        InspectSelection = "ism component %s show"
        InvalidAction = "Invalid component action"
      end
    end
  end
end
