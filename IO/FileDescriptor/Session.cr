# Observe only ISM's console descriptors. Preserve tty detection and the original writes.
class IO::FileDescriptor
    private def unbuffered_write(slice : Bytes) : Nil
        if same?(STDOUT) || same?(STDERR)
            ISM::Log.capture(stream: self, data: slice)
        end

        previous_def(slice: slice)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
