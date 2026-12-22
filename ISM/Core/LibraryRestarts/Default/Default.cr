module ISM
    module Core
        class LibraryRestarts
            module Default

                alias Identity = Tuple(UInt64, UInt64, UInt64)
                ProcessDirectory = "/proc"
                ProcessStatus = "stat"
                ProcessName = "comm"
                ProcessMappings = "maps"
                OwnMappings = "/proc/self/maps"
                ProbeMapping = /\A[0-9a-f]+-[0-9a-f]+ ---p [0-9a-f]+ ([0-9a-f]+):([0-9a-f]+) ([0-9]+) /
                ProcessNumber = /\A[0-9]+\z/
                ExecutableMapping = /\A[0-9a-f]+-[0-9a-f]+ ..x. [0-9a-f]+ ([0-9a-f]+):([0-9a-f]+) ([0-9]+) /
                StartTimeIndex = 19

            end
        end
    end
end
