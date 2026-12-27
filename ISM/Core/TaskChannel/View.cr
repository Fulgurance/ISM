class ISM::Core::TaskChannel

    property viewPath : String?
    getter view : IO::FileDescriptor?

    # One open directory, transferred only after the peer has drained buffered policy data.
    private def transferView(descriptor : Int32?)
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
                raise IO::Error.new(InvalidView)
            end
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
                    raise IO::Error.new(InvalidView)
                end

                @view = IO::FileDescriptor.new(handle.value)

                unless @view.not_nil!.info.directory?
                    raise IO::Error.new(InvalidView)
                end

                break
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
