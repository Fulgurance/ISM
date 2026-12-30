module ISM

    module Core

        module Notification

            module CatalogueDisplay

                module Default

                    Inactive = Core::Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 168, green: 183, blue: 194), indexed: 252, basic: :white)
                    Installed = "Installed"
                    Absent = "Not installed"
                    Control = /[[:cntrl:]]/

                end
            end
        end
    end
end
