module ISM
    module Core
        module Notification
            class PatchDisplay
                # Inspection keeps metadata and a digest only. It cannot supply installation input.
                class Inspection

                    getter information : PatchInformation
                    getter local : Bool
                    getter checksum : String

                    def initialize(path : String, @local : Bool)
                        prefix = path.chomp(PatchInformation::Default::PatchExtension)
                        @information = ISM::Error.guard { PatchInformation.loadConfiguration(path: "#{prefix}#{PatchInformation::Default::DescriptorExtension}") }

                        @checksum = ISM::Error.guard { Digest::SHA512.hexdigest(PatchInformation.readRegular(path: path)) }
                    end

                    def verified : Bool
                        return @checksum == @information.checksum.downcase
                    rescue ismFailure
                        ISM::Error.propagate(ismFailure)
                    end

                end
            end
        end
    end
end
