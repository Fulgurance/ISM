class ISM::Core::TaskChannel

    property viewPath : String?
    getter view : IO::FileDescriptor?

    # Send the executable before any buffered plan bytes on the same socket.
    def sendExecutable
        transferDescriptor(descriptor: Embedded.sourceDescriptor, message: Embedded::Default::InvalidSource)
    rescue failure
        ISM::Error.propagate(failure)
    end

    def receiveExecutable
        transferDescriptor(descriptor: nil, message: Embedded::Default::InvalidSource).not_nil!
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def transferView(descriptor : Int32?)
        if file = transferDescriptor(descriptor: descriptor, message: InvalidView)
            unless file.info.directory?
                file.close
                raise IO::Error.new(InvalidView)
            end

            @view = file
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def transferDescriptor(descriptor : Int32?, message : String) : IO::FileDescriptor?
        token = Accepted
        part = LibC::Iovec.new
        part.iov_base = pointerof(token).as(Void*)
        part.iov_len = 1
        size = sizeof(LibC::Cmsghdr)
        storage = StaticArray(UInt64, 3).new(0_u64)
        header = storage.to_unsafe.as(LibC::Cmsghdr*)
        handle = (storage.to_unsafe.as(UInt8*) + size).as(Int32*)
        packet = LibC::Msghdr.new
        packet.msg_iov = pointerof(part)
        packet.msg_iovlen = 1
        packet.msg_control = header.as(Void*)
        packet.msg_controllen = sizeof(typeof(storage))

        if descriptor
            header.value.cmsg_len = size + sizeof(Int32)
            header.value.cmsg_level = LibC::SOL_SOCKET
            header.value.cmsg_type = Rights
            handle.value = descriptor

            unless LibC.sendmsg(@socket.fd, pointerof(packet), 0) == 1
                raise IO::Error.new(message)
            end

            return nil
        else
            loop do
                count = LibC.recvmsg(@socket.fd, pointerof(packet), CloseOnReceipt)

                if count < 0 && Errno.value == Errno::EAGAIN
                    sleep 1.millisecond
                    next
                end

                unless count == 1 && token == Accepted && (packet.msg_flags & Truncated).zero? &&
                       header.value.cmsg_len == size + sizeof(Int32) && header.value.cmsg_level == LibC::SOL_SOCKET &&
                       header.value.cmsg_type == Rights && handle.value >= 3
                    raise IO::Error.new(message)
                end

                return IO::FileDescriptor.new(handle.value)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
