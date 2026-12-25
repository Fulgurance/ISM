module ISM
    module Storage
        module View
            alias Paint = Core::Colour::Default
            alias Display = Core::Display

            def self.amount(bytes)
                if bytes % Default::GiB == 0
                    "#{bytes // Default::GiB} GiB"
                else
                    "#{bytes // Default::MiB} MiB"
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.ask(text)
                print "\n  #{text.colorize(Paint::Green)} #{"[y/N]".colorize(Paint::Amber)} "
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.safe(value)
                value.to_s.gsub(/[^ -~]/, "?")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.device(item)
                Display.field(label: "Device", value: safe(value: item["path"]), colour: :light_blue)
                Display.field(label: "Model", value: safe(value: item["model"]), colour: :white)
                Display.field(label: "Identity", value: safe(value: item["serial"].to_s.presence || item["wwn"]), colour: :white)
                Display.field(label: "Size", value: amount(bytes: item["size"].as_i64), colour: :light_yellow)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.plan(disk, layout, target)
                Display.heading(text: "Storage plan")
                Display.field(label: "Target", value: target, colour: :light_blue)
                device(item: disk)
                Display.field(label: "Boot", value: layout.boot + " / GPT", colour: Paint::Amber)
                Display.field(label: "Existing data", value: layout.sanitise ? "Sanitise" : layout.wipe ? "Reinitialise" : "Preserve", colour: Paint::Amber)

                if layout.wipe
                    puts "    Existing partitions and their data will be lost".colorize(:red)

                    Discovery.nodes(item: disk).each do |node|
                        puts "    #{safe(value: node["path"]).ljust(22).colorize(:light_blue)}#{safe(value: node["fstype"]).ljust(14).colorize(:green)}#{amount(bytes: node["size"].as_i64).colorize(:light_yellow)}"
                    end
                end

                if layout.encryption
                    Display.field(label: "Encryption", value: "Luks2", colour: Paint::Green)
                end

                if layout.lvm
                    Display.field(label: "Volumes", value: "LVM", colour: Paint::Green)
                end

                puts "\n    Mount point              File system      Size"

                layout.volumes.each do |v|
                    puts "    #{v.point.ljust(25).colorize(:light_cyan)}#{v.fs.ljust(17).colorize(:green)}#{amount(bytes: v.bytes).colorize(:light_yellow)}"
                end

                puts

                if layout.swapFile > 0
                    Display.field(label: "Swap file", value: amount(bytes: layout.swapFile), colour: :light_yellow)
                end

                Display.field(label: "Unallocated", value: amount(bytes: layout.free), colour: :light_yellow)
                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.register(target, mounts)
                Display.heading(text: "Existing storage")
                Display.field(label: "Target", value: target, colour: :light_blue)

                mounts.each do |point, value|
                    fs, _, id = Array(String).from_json(value)

                    puts "    #{point.ljust(16).colorize(:light_cyan)}#{safe(value: fs).ljust(10).colorize(:green)}#{safe(value: id)}"
                end

                puts "\n    Existing files and partitions will stay unchanged."
                ask(text: "Register this storage for the selected root path?")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.show(path)
                target = Registry.root
                disks = Discovery.inventory

                Display.heading(text: "Storage")
                Display.field(label: "Target", value: target, colour: :light_blue)

                if Registry.read(target: target, name: Default::Journal)
                    Display.field(label: "Status", value: "Interrupted transaction", colour: Paint::Red)
                elsif expected = Registry.read(target: target, name: Default::ActiveFile)
                    actual = Discovery.mounts(root: target)
                    status = expected == actual ? "Configured" : actual["/"]? ? "Inconsistent" : "Inactive"

                    Display.field(label: "Status", value: status, colour: status == "Configured" ? Paint::Green : Paint::Red)
                else
                    Display.field(label: "Status", value: Discovery.mounts(root: target).has_key?("/") ? "Detected" : "Unconfigured", colour: Paint::Amber)
                end

                if Registry.pending
                    puts "    #{Default::Pending.colorize(Paint::Amber)}"
                end

                if path
                    item = disks.find { |d| d["path"].as_s == path } || raise ArgumentError.new("Unknown storage device")

                    device(item: item)

                    Discovery.nodes(item: item).each do |node|
                        points = node["mountpoints"].as_a.map { |v| safe(value: v) }.join(", ")

                        puts "    #{safe(value: node["path"]).ljust(22).colorize(:light_blue)}#{safe(value: node["fstype"]).ljust(14).colorize(:green)}#{amount(bytes: node["size"].as_i64).ljust(14).colorize(:light_yellow)}#{points.colorize(:light_cyan)}"
                    end
                else
                    puts "\n    Device              Model                     Size         Status"

                    disks.each do |item|
                        nodes = Discovery.nodes(item: item)
                        points = nodes.flat_map { |n| n["mountpoints"].as_a }.compact_map(&.as_s?)
                        status = points.includes?("/") ? "System disk" : points.empty? ? "Unmounted" : "Mounted"
                        model = safe(value: item["model"]).presence || "Unknown"

                        puts "    #{safe(value: item["path"]).ljust(20).colorize(:light_blue)}#{model[0, 25].ljust(26)}#{amount(bytes: item["size"].as_i64).ljust(13).colorize(:light_yellow)}#{status.colorize(Paint::Amber)}"
                    end
                end

                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
