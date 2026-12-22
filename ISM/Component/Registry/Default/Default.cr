module ISM
  class Component::Registry
    module Default
      ComponentPrefix = "Component:"
      Invalid         = "Invalid applied component record"
      Title           = "\n  System configuration"
      DefaultLabel    = " (default)"
      AbiLabel        = " (64Bits)"
      Requests        = "\n  Requested software\n"
      Pending         = "Pending changes"
      Current         = "Up to date"
      Missing         = "Missing selections"
      Required        = "System plan requires resolution"
      Action          = "Run ism plan resolve before retrying."
      NoRoots         = "Open the component port and select the required components."
      Question        = "Apply the selected system configuration?"
      Completed       = "\n  System configuration applied\n"
      Compare         = "Comparing selected and applied components"
      Calculation     = "System plan: "
      Instruction     = "\n    Run ism plan resolve to apply the changes."
      Activates       = "activates"
      Deactivates     = "deactivates"
      KeyPattern      = /\AComponent:[\w-]+\z/
    end
  end
end
