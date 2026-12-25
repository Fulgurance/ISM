module ISM
    class Software
        module Publication
            def self.validate(software : Information)
                if lines = software.resources[Default::Manager]?
                    unless lines.map(&.strip) == [Default::Backend] && software.declarations("COMPONENTS").has_key?("Init")
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end
                end

                services(software: software)
                stages(software: software)
                catalogue(software: software)
                noticeLines(software: software)
            rescue failure
                ISM::Error.propagate(failure)
            end
        end
    end
end
