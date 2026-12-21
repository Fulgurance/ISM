module ISM

    module Core

        # The CLI adopts orphaned descendants even if they create their own session.
        # Only the CLI enables supervision, never the generated installer.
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

            def self.supervise(enabled : Bool)
                result = LibC.setChildSubreaper(Default::SetChildSubreaper, enabled ? 1 : 0, 0, 0, 0)

                if result.negative?
                    raise RuntimeError.from_errno(Default::SupervisionFailure)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Check every worker thread. A child can be launched by any of them.
            private def self.childIds : Set(Int32)
                children = Set(Int32).new

                Dir.each_child(Default::ThreadDirectory) do |thread|
                    path = File.join(Default::ThreadDirectory, thread, Default::ChildrenFile)

                    begin
                        File.read(path).split.each do |entry|
                            children << entry.to_i
                        end
                    rescue File::NotFoundError
                        # A worker exited while we were reading the thread directory.
                        next
                    end
                end
                return children.empty? ? findChildren : children
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Some Linux kernels omit the per-thread children file. Only waitpid
            # can confirm that an entry from the process directory is our child.
            private def self.findChildren : Set(Int32)
                children = Set(Int32).new

                Dir.each_child(Default::ProcessDirectory) do |entry|
                    pid = entry.to_i?

                    if pid && pid.positive? && LibC.waitpid(pid, out status, LibC::WNOHANG).zero?
                        children << pid
                    end
                end
                return children
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # During shutdown the interrupted Process#wait will never resume.
            # Reap exited children and check for descendants adopted since the last scan.
            private def self.childrenRemain? : Bool
                loop do
                    result = LibC.waitpid(-1, out status, LibC::WNOHANG)

                    if result.zero?
                        return true
                    end
                    if result.negative?
                        if Errno.value == Errno::ECHILD
                            return false
                        end
                        if Errno.value == Errno::EINTR
                            next
                        end
                        raise RuntimeError.from_errno(Default::WaitFailure)
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Pin the process before checking parentage. Never signal a recycled PID.
            private def self.signalChild(pid : Int32, signal : Signal)
                descriptor = LibC.openProcessDescriptor(pid, 0)

                if descriptor.negative?
                    if Errno.value == Errno::ESRCH
                        return
                    end
                    raise RuntimeError.from_errno(Default::SignalFailure % pid)
                end

                begin
                    if LibC.waitpid(pid, out status, LibC::WNOHANG).zero?
                        sendSignal(descriptor: descriptor, signal: signal, pid: pid)
                    end
                ensure
                    LibC.close(descriptor)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # A build command can still be running under a different uid.
            private def self.sendSignal(descriptor : Int32, signal : Signal, pid : Int32)
                result = LibC.signalProcessDescriptor(descriptor, signal.value, Pointer(Void).null, 0)
                error = Errno.value

                if result.negative? && error == Errno::EPERM
                    Core::Security.runAsSuperUser do
                        result = LibC.signalProcessDescriptor(descriptor, signal.value, Pointer(Void).null, 0)
                        error = Errno.value
                    end
                end

                if result.negative? && error != Errno::ESRCH
                    raise RuntimeError.from_os_error(Default::SignalFailure % pid, error)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Keep the locks until the last child exits. Allow cleanup before forcing a stop.
            def self.stop
                deadline = Time.instant + Default::GracePeriod
                requested = Set(Int32).new
                warned = false

                while childrenRemain?
                    force = Time.instant >= deadline

                    childIds.each do |pid|
                        if force
                            signalChild(pid: pid, signal: Signal::KILL)
                        elsif requested.add?(pid)
                            signalChild(pid: pid, signal: Signal::TERM)
                        end
                    end
                    if force && !warned
                        STDERR.puts Default::WaitingForExit
                        warned = true
                    end
                    # Do not resume the interrupted installation fiber during exit.
                    LibC.pauseInstallationCleanup(Default::PollMicroseconds)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
