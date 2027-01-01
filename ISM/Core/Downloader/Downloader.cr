require "http/client"
require "./Default/Default"

lib LibC

    fun geteuid : UInt32
    fun sourceUid = setresuid(real : UInt32, effective : UInt32, saved : UInt32) : Int
    fun sourceGid = setresgid(real : UInt32, effective : UInt32, saved : UInt32) : Int
    fun sourceGroups = setgroups(count : SizeT, list : UInt32*) : Int
    fun sourceLimit = prctl(option : Int, a : ULong, b : ULong, c : ULong, d : ULong) : Int
end

module ISM::Core::Downloader

    class Retry < IO::Error
    end

    def self.restrict
        id = Default::Account

        if LibC.sourceLimit(38, 1, 0, 0, 0) != 0
            raise Default::Restricted
        end

        if LibC.geteuid == 0
            if LibC.sourceGroups(0, Pointer(UInt32).null) != 0 || LibC.sourceGid(id, id, id) != 0 || LibC.sourceUid(id, id, id) != 0
                raise Default::Restricted
            end
        end

        if LibC.getuid == 0 || LibC.geteuid == 0 || LibC.sourceLimit(4, 0, 0, 0, 0) != 0
            raise Default::Restricted
        end

        # Inherited handles survived exec. Preserve the runtime’s new close-on-exec handles.
        Dir.children("/proc/self/fd").each do |name|
            fd = name.to_i

            if fd > 2
                flags = LibC.fcntl(fd, LibC::F_GETFD, 0)

                if flags >= 0 && (flags & LibC::FD_CLOEXEC).zero? && LibC.close(fd) != 0
                    raise Default::Restricted
                end
            end
        end
    rescue failure
        raise failure
    end

    def self.fetch(url : String, limit : Int64, offset : Int64, exact : Bool, validator : String?)
        origin = URI.parse(url)
        current = origin

        unless origin.scheme == Default::Scheme && origin.host.presence && 0 <= offset < limit
            raise Default::Invalid
        end

        (Default::Redirects + 1).times do
            unless current.scheme == origin.scheme && current.host == origin.host && current.port == origin.port &&
                   !current.user && !current.password && !current.fragment && !current.to_s.matches?(/[\x00-\x20\\]/)
                raise Default::Redirect
            end

            headers = HTTP::Headers{"Accept-Encoding" => "identity", "Connection" => "close"}

            if validator && !validator.empty?
                unless !exact && offset.zero? && Default::Tag.matches?(validator)
                    raise Default::Invalid
                end

                headers["If-None-Match"] = validator
            end

            if offset > 0
                headers["Range"] = "bytes=#{offset}-"
            end

            client = HTTP::Client.new(current)
            client.connect_timeout = Default::Timeout
            client.read_timeout = Default::Timeout
            client.write_timeout = Default::Timeout

            streaming = false

            begin
                client.get(current.request_target, headers: headers) do |response|
                    fields = response.headers
                    code = response.status_code

                    if code.in?(301, 302, 303, 307, 308)
                        current = current.resolve(fields["Location"])
                        next
                    elsif code >= 500 || code.in?(408, 429)
                        raise Retry.new("HTTP #{code}")
                    end

                    if code == 304 && validator && !validator.empty? && fields.fetch("ETag", validator) == validator
                        STDOUT.write_byte(3_u8)
                        STDOUT.flush
                        return
                    end

                    start = 0_i64

                    if code == 206 && offset > 0 && fields["Content-Range"]? == "bytes #{offset}-#{limit - 1}/#{limit}"
                        start = offset
                    elsif code != 200 || fields.has_key?("Content-Range")
                        raise "Unexpected HTTP #{code} or byte range"
                    end

                    length = fields["Content-Length"]?.try(&.to_i64)

                    if fields.fetch("Content-Encoding", "identity") != "identity" ||
                       (length && (length < 0 || length > limit - start || (exact && length != limit - start)))
                        raise Default::Invalid
                    end

                    if validator
                        tag = fields.fetch("ETag", "")

                        STDOUT.write_byte(2_u8)
                        STDOUT.puts(Default::Tag.matches?(tag) ? tag : "")
                    else
                        STDOUT.write_byte(start > 0 ? 1_u8 : 0_u8)
                    end
                    STDOUT.flush

                    streaming = true
                    total = IO.copy(response.body_io, STDOUT, limit - start + 1)
                    STDOUT.flush

                    if total > limit - start
                        streaming = false
                        raise Default::Invalid
                    elsif (exact && total != limit - start) || (length && length != total)
                        raise Retry.new("Incomplete response")
                    end

                    streaming = false
                    return
                end
            rescue failure : OpenSSL::SSL::Error
                if streaming
                    raise Retry.new("Interrupted HTTPS transfer", cause: failure)
                end

                raise failure
            ensure
                begin
                    client.close
                rescue failure : OpenSSL::SSL::Error
                    if streaming
                        raise Retry.new("Interrupted HTTPS transfer", cause: failure)
                    end

                    raise failure
                end
            end
        end

        raise Default::Redirect
    rescue failure
        raise failure
    end
end

begin
    ISM::Core::Downloader.restrict
    ISM::Core::Downloader.fetch(url: ARGV[0], limit: ARGV[1].to_i64, offset: ARGV[2].to_i64, exact: ARGV[3] == "true", validator: ARGV[4]?)
rescue failure : OpenSSL::Error
    STDERR.print(failure.message.to_s.byte_slice(0, 512))
    exit ISM::Core::Downloader::Default::Reject
rescue failure : IO::Error
    STDERR.print(failure.message.to_s.byte_slice(0, 512))
    exit ISM::Core::Downloader::Default::Retry
rescue failure
    STDERR.print(failure.message.to_s.byte_slice(0, 512))
    exit ISM::Core::Downloader::Default::Reject
end
