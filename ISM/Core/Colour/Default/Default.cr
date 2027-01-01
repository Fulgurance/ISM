module ISM

    module Core

        module Colour

            module Default

                Green = :green
                Red = :red
                White = :white
                Yellow = :yellow
                WarningBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(255, 213, 64), indexed: 220, basic: :yellow)
                WarningForeground = :black
                ErrorBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(184, 32, 48), indexed: 124, basic: :red)
                Magenta = :magenta
                DarkGray = :dark_gray
                BrightRed = :light_red
                BrightMagenta = :light_magenta

                SoftRed = Colour.selectColour(rgb: Colorize::ColorRGB.new(255, 100, 100), indexed: 203, basic: :light_red)
                Amber = Colour.selectColour(rgb: Colorize::ColorRGB.new(255, 170, 0), indexed: 214, basic: :light_yellow)
                Purple = Colour.selectColour(rgb: Colorize::ColorRGB.new(167, 114, 235), indexed: 135, basic: :light_magenta)
                Lavender = Colour.selectColour(rgb: Colorize::ColorRGB.new(196, 181, 253), indexed: 183, basic: :light_magenta)
                Implementation = Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 240, green: 168, blue: 206), indexed: 218, basic: :light_magenta)
                Group = Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 245, green: 207, blue: 119), indexed: 221, basic: :yellow)
                ConfigurationTypes = {
                    "port" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 215, green: 186, blue: 248), indexed: 183, basic: :light_magenta),
                    "boolean" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 185, green: 215, blue: 143), indexed: 150, basic: :green),
                    "integer" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 213, blue: 64), indexed: 220, basic: :yellow),
                    "address" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 233, green: 206, blue: 139), indexed: 222, basic: :yellow),
                    "decimal" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 187, blue: 126), indexed: 215, basic: :light_yellow),
                    "directory" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 184, green: 163, blue: 240), indexed: 141, basic: :magenta),
                    "flag" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 148, blue: 77), indexed: 209, basic: :light_yellow),
                    "hostname" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 231, green: 199, blue: 146), indexed: 222, basic: :yellow),
                    "list" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 240, green: 168, blue: 222), indexed: 218, basic: :light_magenta),
                    "relativepath" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 221, green: 201, blue: 253), indexed: 225, basic: :light_magenta),
                    "size" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 245, green: 223, blue: 154), indexed: 223, basic: :yellow),
                    "duration" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 167, blue: 140), indexed: 209, basic: :light_yellow),
                    "string" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 220, green: 228, blue: 234), indexed: 253, basic: :white),
                    "enumeration" => Purple,
                    "path" => Purple,
                    "secret" => DarkGray,
                }
                Argument = Lavender
                Owner = Green
                Flags = ConfigurationTypes["flag"]
                Count = ConfigurationTypes["integer"]
                Missing = {"", "unset", "none", "unknown", "?", "unavailable", "not installed", "n/a"}
                States = {
                    "automatic" => Amber, "interactive" => Amber, "high" => Amber, "required" => Amber,
                    "equivalent" => Amber, "reduced" => Amber, "inherit" => Amber, "medium" => Yellow,
                    "enabled" => Green, "yes" => Green, "low" => Green, "installed" => Green,
                    "disabled" => Red, "no" => Red, "strict" => SoftRed, "critical" => SoftRed,
                    "permissive" => Lavender,
                }
                ValueRoles = {
                    "Architecture" => "port", "OS" => "port", "Operating system" => "port", "ABI" => "port",
                    "Vendor" => "port", "Memory per job" => "size", "Build jobs" => "integer", "Number" => "integer",
                    "CFLAGS" => "flag", "CXXFLAGS" => "flag", "LDFLAGS" => "flag",
                    "Compiler flags" => "flag", "ANSI colour" => "list", "ANSI color" => "list",
                }
                Keywords = /host policy|CompilationPolicy\.inf|withOption=Pass1|\b[A-Za-z][A-Za-z0-9_]*\b/
                SoftwareVersion = SoftRed
                PortName = SoftRed
                ErrorDetails = SoftRed
                FileExtension = SoftRed
                MessageBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(80, 80, 80), indexed: 239, basic: :dark_gray)
                FrameTitle = :light_green
                FrameTitleBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 42, green: 70, blue: 73), indexed: 238, basic: :dark_gray)
                BuildOutputBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(27, 48, 52), indexed: 235, basic: :dark_gray)
                InstallationBandBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(36, 64, 60), indexed: 23, basic: :green)

                TitleBackground = InstallationBandBackground
                ConsoleHighlights = {:light_red, :light_yellow, :light_green, :light_magenta}
                ConsoleTrails = {:red, :yellow, :green, :magenta}
                ConsoleFramesPerColour = 20
                AnimationCycleFrames = 120
                AnimationHalfCycleFrames = 60
                AnimationChannelFrames = 20
                AnimationChannelStep = 10
                AnimationChannelMinimum = 55
                AnimationChannelMaximum = 255
                AnimationTrailBackground = 40
                AnimationTrailScale = 4

            end
        end
    end
end
