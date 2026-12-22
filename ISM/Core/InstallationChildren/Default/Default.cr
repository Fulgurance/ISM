module ISM
    module Core
        module InstallationChildren
            module Default

                SetChildSubreaper = 36
                ProcessDirectory = "/proc"
                ThreadDirectory = "/proc/self/task"
                ChildrenFile = "children"
                GracePeriod = 3.seconds
                PollMicroseconds = 25_000_u32
                SupervisionFailure = "Cannot supervise installation processes"
                WaitFailure = "Cannot check installation processes"
                SignalFailure = "Cannot stop installation process %s"
                WaitingForExit = "\nWaiting for the remaining installation processes to stop."

            end
        end
    end
end
