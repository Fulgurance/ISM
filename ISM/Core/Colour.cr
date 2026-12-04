module ISM

    module Core

        module Colour

            module Default

                Green = :green
                Red = :red
                White = :white
                Yellow = :yellow
                Magenta = :magenta
                DarkGray = :dark_gray
                Blue = :blue
                BrightRed = :light_red
                BrightMagenta = :light_magenta

                SoftRed = Colorize::ColorRGB.new(255, 100, 100)
                Amber = Colorize::ColorRGB.new(255, 170, 0)
                Purple = Colorize::ColorRGB.new(167, 114, 235)
                SoftwareVersion = SoftRed
                PortName = SoftRed
                ErrorDetails = SoftRed
                FileExtension = SoftRed
                MessageBackground = Colorize::ColorRGB.new(80, 80, 80)
                BuildOutputBackground = Colorize::ColorRGB.new(27, 48, 52)
                InstallationBandBackground = Colorize::ColorRGB.new(36, 64, 60)

                AnimationCycleFrames = 120
                AnimationHalfCycleFrames = 60
                AnimationChannelFrames = 20
                AnimationChannelStep = 10
                AnimationChannelMinimum = 55
                AnimationChannelMaximum = 255
                AnimationTrailBackground = 40
                AnimationTrailScale = 4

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
            end

        end

    end

end
