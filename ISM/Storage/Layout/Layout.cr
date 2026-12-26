module ISM
    module Storage
        class Layout
            getter volumes = [] of Volume
            getter boot = ""
            getter encryption = false
            getter lvm = false
            getter wipe = false
            getter sanitise = false
            getter swapFile = 0_i64
            getter free = 0_i64

            def size(value : String) : Int64
                m = /\A([1-9][0-9]{0,8})(MiB|GiB|TiB)\z/.match(value) || raise ArgumentError.new("Use a positive size in MiB, GiB or TiB")

                m[1].to_i64 * {"MiB" => Default::MiB, "GiB" => Default::GiB, "TiB" => 1024_i64 * Default::GiB}[m[2]]
            rescue OverflowError
                raise ArgumentError.new("Storage size exceeds the supported range")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.saved(fields)
                capacity = Array(String).from_json(fields["identity"])[1].to_i64

                new.parse(args: Array(String).from_json(fields["args"]), capacity: capacity, efi: fields["boot"] == Default::AutomaticEfi, replace: replacement?(fields: fields))
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.replacement?(fields)
                case fields[Default::Operation]?
                when Default::Reinitialise
                    true
                when Default::PrepareDisk
                    false
                else
                    raise ArgumentError.new(Default::MissingOperation)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def parse(args : Array(String), capacity : Int64, efi : Bool, replace : Bool)
                options = Hash(String, String).new
                specs = Hash(String, Array(String)).new

                args.each do |arg|
                    requested, equal, value = arg.partition('=')
                    key = (Default::Flags + Default::Layout).find { |name| name.downcase == requested.downcase } || requested

                    if key == "withMountPoint"
                        fields = value.split(':')
                        point = fields.first

                        unless fields.size <= 3 && (point == "/" || point != "/boot/efi" && point.matches?(%r{\A/(?:home|root|var|srv|opt|tmp|usr|boot|data)(?:/[A-Za-z0-9_-]+)*\z})) && !specs.has_key?(point)
                            raise ArgumentError.new("Invalid or duplicate mount point #{point}")
                        end

                        specs[point] = fields
                    elsif options.has_key?(key) || !(Default::Flags.includes?(key) && equal.empty? || Default::Layout.includes?(key) && !value.empty?)
                        raise ArgumentError.new("Unknown, incomplete or duplicate storage argument #{key}")
                    else
                        options[key] = value
                    end
                end

                @boot = options.fetch("withBootMode", efi ? Default::AutomaticEfi : "Bios")
                @encryption = options.has_key?("withEncryption")
                @lvm = options.has_key?("withLvm")
                @wipe = replace
                @sanitise = options.has_key?("withSanitisation")

                unless %w(Uefi Bios).includes?(@boot) && options.fetch("withPartitionTable", "Gpt") == "Gpt" && options.fetch("withEncryption", "Luks2") == "Luks2"
                    raise ArgumentError.new("Expected Uefi or Bios, Gpt and Luks2")
                end

                if (@wipe && @sanitise) || (options.has_key?("withSwap") && options.has_key?("withSwapFile")) || (@boot == "Bios" && options.has_key?("withEfiSize"))
                    raise ArgumentError.new("Conflicting storage arguments")
                end

                base = options.fetch("withFileSystem", "Ext4")
                reserve = 4_i64 * Default::MiB
                requested = [] of Volume

                unless Default::Create.includes?(base)
                    raise ArgumentError.new("Unsupported default filesystem #{base}")
                end

                if @boot == "Uefi"
                    esp = size(value: options.fetch("withEfiSize", "1GiB"))

                    if esp < 260 * Default::MiB
                        raise ArgumentError.new("EFI partition must be at least 260 MiB")
                    end

                    @volumes << Volume.new(point: "/boot/efi", fs: "Fat32", bytes: esp)
                else
                    @volumes << Volume.new(point: "BIOS", fs: "BiosBoot", bytes: 2 * Default::MiB)
                end

                specs["/"] ||= ["/"]

                if @encryption || @lvm
                    specs["/boot"] ||= ["/boot", "Ext4", "1GiB"]
                    reserve += 64_i64 * Default::MiB
                end

                specs.keys.sort.each do |point|
                    fields = specs[point]
                    fs = fields[1]?.presence || base
                    amount = fields[2]?.presence.try { |v| size(value: v) } || 0_i64

                    if point == "/" && options.has_key?("withFileSystem") && fs != base
                        raise ArgumentError.new("Conflicting root filesystems")
                    end

                    unless Default::Create.includes?(fs)
                        raise ArgumentError.new("Unsupported filesystem #{fs}")
                    end

                    requested << Volume.new(point: point, fs: fs, bytes: amount)
                end

                if swap = options["withSwap"]?
                    requested << Volume.new(point: "swap", fs: "Swap", bytes: size(value: swap))
                end

                if value = options["withSwapFile"]?
                    @swapFile = size(value: value)

                    unless requested.first.fs == "Ext4"
                        raise ArgumentError.new("Swap files require an Ext4 root")
                    end
                end

                remaining = capacity - reserve - @volumes.sum(&.bytes) - requested.sum(&.bytes)
                count = requested.count(&.bytes.zero?)
                unit = @lvm ? 4 * Default::MiB : Default::MiB
                share = remaining // count.clamp(1, Int32::MAX) // unit * unit

                if remaining < 0 || count > 0 && share <= 0
                    raise ArgumentError.new("Insufficient disk capacity")
                end

                requested.each do |v|
                    bytes = v.bytes.zero? ? share : v.bytes
                    minimum = v.point == "/" ? Default::GiB + @swapFile : 256 * Default::MiB

                    if bytes < minimum || bytes % unit != 0
                        raise ArgumentError.new("Volume too small or misaligned for #{v.point}")
                    end

                    @volumes << Volume.new(point: v.point, fs: v.fs, bytes: bytes)
                end

                if @encryption && requested.any? { |volume| volume.point == "/boot" && volume.fs != "Ext4" }
                    raise ArgumentError.new("Encrypted layouts require an Ext4 boot partition")
                end

                if @encryption && !@lvm && requested.any? { |volume| !{"/", "/boot"}.includes?(volume.point) }
                    raise ArgumentError.new("Multiple encrypted volumes require withLvm")
                end

                if @volumes.size > 128 || @volumes.any? { |volume| volume.point.starts_with?("/boot/") && volume.point != "/boot/efi" }
                    raise ArgumentError.new("Unsupported partition layout")
                end

                @free = remaining - count.to_i64 * share
                self
            rescue OverflowError
                raise ArgumentError.new("Storage allocation exceeds the supported range")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
