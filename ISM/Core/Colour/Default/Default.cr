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
                Blue = :blue
                BrightRed = :light_red
                BrightMagenta = :light_magenta

                SoftRed = Colour.selectColour(rgb: Colorize::ColorRGB.new(255, 100, 100), indexed: 203, basic: :light_red)
                Amber = Colour.selectColour(rgb: Colorize::ColorRGB.new(255, 170, 0), indexed: 214, basic: :light_yellow)
                Purple = Colour.selectColour(rgb: Colorize::ColorRGB.new(167, 114, 235), indexed: 135, basic: :light_magenta)
                Lavender = Colour.selectColour(rgb: Colorize::ColorRGB.new(196, 181, 253), indexed: 183, basic: :light_magenta)
                ConfigurationTypes = {
                    "port" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 135, green: 182, blue: 255), indexed: 111, basic: :light_blue),
                    "boolean" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 75, green: 201, blue: 195), indexed: 80, basic: :cyan),
                    "integer" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 213, blue: 64), indexed: 220, basic: :yellow),
                    "address" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 143, green: 207, blue: 252), indexed: 117, basic: :light_blue),
                    "decimal" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 187, blue: 126), indexed: 215, basic: :light_yellow),
                    "directory" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 184, green: 163, blue: 240), indexed: 141, basic: :magenta),
                    "flag" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 147, green: 228, blue: 193), indexed: 121, basic: :light_cyan),
                    "hostname" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 160, green: 201, blue: 241), indexed: 153, basic: :blue),
                    "list" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 240, green: 168, blue: 222), indexed: 218, basic: :light_magenta),
                    "relativepath" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 221, green: 201, blue: 253), indexed: 225, basic: :light_magenta),
                    "size" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 245, green: 223, blue: 154), indexed: 223, basic: :yellow),
                    "duration" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 255, green: 167, blue: 140), indexed: 209, basic: :light_yellow),
                    "string" => Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 220, green: 228, blue: 234), indexed: 253, basic: :white),
                    "enumeration" => Purple,
                    "path" => Lavender,
                    "secret" => DarkGray,
                }
                SoftwareVersion = SoftRed
                PortName = SoftRed
                ErrorDetails = SoftRed
                FileExtension = SoftRed
                MessageBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(80, 80, 80), indexed: 239, basic: :blue)
                FrameTitle = :light_green
                FrameTitleBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(red: 42, green: 70, blue: 73), indexed: 238, basic: :dark_gray)
                BuildOutputBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(27, 48, 52), indexed: 235, basic: :blue)
                InstallationBandBackground = Colour.selectColour(rgb: Colorize::ColorRGB.new(36, 64, 60), indexed: 23, basic: :green)

                TitleBackground = InstallationBandBackground
                ConsoleHighlights = {:light_red, :light_yellow, :light_green, :light_cyan, :light_blue, :light_magenta}
                ConsoleTrails = {:red, :yellow, :green, :cyan, :blue, :magenta}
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
