module ISM
  module Component
    class Registry
      module Default
        ComponentKind = "Component"
        Automatic = "automatic"
        SelectionField = "SELECTION"
        MaximumField = "MAXIMUM"
        SingleMaximum = "1"
        Select = "select"
        Activate = "activate"
        Deactivate = "deactivate"
        SelectAnotherLanguage = "Select another default language first"
        AutomaticActions = "managed automatically"
        SingleReason = "%s accepts one selection at a time."
        MultipleReason = "%s accepts multiple selections."
        AutomaticReason = "ISM manages %s automatically."
        ReplaceSelection = "ism component %s select %s"
        AddSelection = "ism component %s activate %s"
        InspectSelection = "ism component %s show"
        InvalidAction = "Invalid component action"
      end
    end
  end
end
