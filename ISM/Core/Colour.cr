module ISM

    module Core

        module Colour

            alias Value = Symbol | Colorize::Color256 | Colorize::ColorRGB

            # Select one colour per role before the first frame is drawn.
            def self.selectColour(rgb : Colorize::ColorRGB, indexed : UInt8, basic : Symbol) : Value
                if Terminal.supportsTrueColour
                    return rgb
                end

                if Terminal.supports256Colours
                    return Colorize::Color256.new(indexed)
                end

                return basic
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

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

            # Preserve the sweep position while adapting the head and trail to the available palette.
            def self.animationColour(frame : Int32, distance : Int32 = 0) : Value
                if !Terminal.supports256Colours
                    index = (frame // Default::ConsoleFramesPerColour) % Default::ConsoleHighlights.size

                    if distance == 0
                        return Default::ConsoleHighlights[index]
                    elsif distance == 1
                        return Default::ConsoleTrails[index]
                    elsif distance == 2
                        return :light_gray
                    end

                    return Default::DarkGray
                end

                colour = calculationHighlight(frame: frame)

                if distance > 0
                    colour = calculationTrail(highlight: colour, distance: distance)
                end

                if Terminal.supportsTrueColour
                    return colour
                end

                red = cubeLevel(channel: colour.red)
                green = cubeLevel(channel: colour.green)
                blue = cubeLevel(channel: colour.blue)
                return Colorize::Color256.new((16 + 36 * red + 6 * green + blue).to_u8)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Map one channel to the six xterm cube levels, starting at 0 and 95.
            private def self.cubeLevel(channel : UInt8) : Int32
                if channel < 48
                    return 0
                end

                return Math.max(1, (channel.to_i - 35) // 40)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Cycles the calculation highlight through red, blue and green.
            # Example: the first 20 frames increase the red channel.
            def self.calculationHighlight(frame : Int32) : Colorize::ColorRGB
                phase = frame % Default::AnimationCycleFrames
                step = phase % Default::AnimationHalfCycleFrames
                channelFrames = Default::AnimationChannelFrames
                channelStep = Default::AnimationChannelStep
                red = step.clamp(0, channelFrames) * channelStep
                blue = (step - channelFrames).clamp(0, channelFrames) * channelStep
                green = (step - channelFrames * 2).clamp(0, channelFrames) * channelStep

                if phase >= Default::AnimationHalfCycleFrames
                    maximum = Default::AnimationChannelMaximum
                    return Colorize::ColorRGB.new((maximum - red).to_u8, (maximum - green).to_u8, (maximum - blue).to_u8)
                end

                minimum = Default::AnimationChannelMinimum
                return Colorize::ColorRGB.new((minimum + red).to_u8, (minimum + green).to_u8, (minimum + blue).to_u8)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Blends the highlight toward the animation background as the trail gets farther away.
            # Example: distance one preserves more of the highlight than distance three.
            def self.calculationTrail(highlight : Colorize::ColorRGB, distance : Int32) : Colorize::ColorRGB
                scale = Default::AnimationTrailScale
                weight = scale - distance
                background = Default::AnimationTrailBackground * distance
                red = (highlight.red.to_i * weight + background) // scale
                green = (highlight.green.to_i * weight + background) // scale
                blue = (highlight.blue.to_i * weight + background) // scale
                return Colorize::ColorRGB.new(red.to_u8, green.to_u8, blue.to_u8)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
