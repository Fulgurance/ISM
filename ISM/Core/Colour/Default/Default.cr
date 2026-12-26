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
