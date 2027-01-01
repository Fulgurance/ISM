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

            def self.ask(text, warning = false)
                background = warning ? Paint::WarningBackground : Paint::Green
                label = Colorize.enabled? ? " #{text} ".colorize(Paint::WarningForeground).back(background).to_s : text
                yes = CommandLine::Default::YesShortReplyOption.colorize(Paint::Green)
                no = CommandLine::Default::NoShortReplyOption.colorize(Paint::Red)

                print "\n  #{label} #{yes} #{"/".colorize(Paint::White)} #{no} "
                STDOUT.flush
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.safe(value)
                value.to_s.gsub(/[^ -~]/, "?")
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.directory(path, info, parent = false)
                Display.heading(text: Default::DirectoryHeading)

                if parent
                    Display.field(label: Default::UnsafeParent, value: path, colour: Paint::Purple)
                else
                    Display.field(label: "Target", value: path, colour: Paint::Purple)
                    Display.field(label: "Status", value: info ? Default::Vacant : Default::Absent, colour: Paint::Amber)
                end

                puts

                if info
                    user = System::User.find_by?(id: info.owner_id).try(&.username) || info.owner_id
                    group = System::Group.find_by?(id: info.group_id).try(&.name) || info.group_id
                    owner = safe(value: "#{user}:#{group}")
                    mode = Default::ModeText % info.permissions.value

                    if parent
                        Core::Interface.field(label: Default::Ownership, value: Core::Interface.ownership(text: owner))
                        Display.field(label: Default::Permissions, value: mode, colour: Paint::SoftRed)
                        puts
                        puts Default::ParentNotice
                        return
                    end

                    puts Default::Comparison
                    puts "    #{Default::Ownership.ljust(16)}#{Core::Interface.pad(text: Core::Interface.ownership(text: owner), width: 24)}#{Core::Interface.ownership(text: Default::RootOwner)}"
                    puts "    #{Default::Permissions.ljust(16)}#{mode.ljust(24).colorize(Paint::SoftRed)}#{(Default::ModeText % Default::Mode).colorize(Paint::SoftRed)}"
                    puts
                    puts Default::RepairNotice % path.colorize(Paint::Purple)
                    ask(text: Default::RepairDirectory, warning: true)
                else
                    Core::Interface.field(label: Default::Ownership, value: Core::Interface.ownership(text: Default::RootOwner))
                    Display.field(label: Default::Permissions, value: Default::ModeText % Default::Mode, colour: Paint::SoftRed)
                    puts
                    puts Default::CreateNotice
                    ask(text: Default::CreateDirectory)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.device(item)
                Display.field(label: "Device", value: safe(value: item["path"]), colour: Paint::Purple)
                Display.field(label: "Model", value: safe(value: item["model"]), colour: :white)
                Display.field(label: "Identity", value: safe(value: item["serial"].to_s.presence || item["wwn"]), colour: Paint::SoftRed)
                Display.field(label: "Size", value: amount(bytes: item["size"].as_i64), colour: :light_yellow)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.plan(disk, layout, target, resolving = false)
                Display.heading(text: "Storage plan")
                Display.field(label: "Target", value: target, colour: Paint::Purple)
                device(item: disk)
                Display.field(label: "Boot", value: layout.boot + Default::Table, colour: Paint::Amber)
                continuing = resolving && Registry.read(target: target, name: Default::Journal)
                action = continuing ? Default::ResumeData : layout.sanitise ? "Sanitise" : layout.wipe ? "Reinitialise" : "Preserve"

                Display.field(label: "Existing data", value: action, colour: Paint::Amber)

                if continuing
                    puts Default::ResumeNotice
                elsif layout.wipe
                    unless resolving
                        puts Default::EraseWarning.colorize(Paint::SoftRed)
                    end

                    existingRows(disk: disk)
                end

                volumes(layout: layout)
                Display.field(label: "Unallocated", value: amount(bytes: layout.free), colour: :light_yellow)
                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Read the saved proposal even when the device has since been disconnected.
            def self.proposal(fields, target)
                identity = Array(String).from_json(fields["identity"])
                capacity = identity[1].to_i64
                model = safe(value: identity[2]).presence || Default::UnknownModel
                path = safe(value: fields["path"])
                layout = Layout.saved(fields: fields)

                Display.heading(text: Default::PendingTitle)
                Display.field(label: "Target", value: target, colour: Paint::Purple)
                print "    #{"Device".ljust(16).colorize(Paint::White)}#{path.colorize(Paint::Purple)}"
                puts "    #{model[0, 25].colorize(Paint::White)}    #{amount(bytes: capacity).colorize(:light_yellow)}"
                Display.field(label: Default::PlannedAction, value: layout.wipe ? Default::Reinitialise : Default::PrepareDisk, colour: Paint::Amber)
                Display.field(label: "Boot", value: layout.boot + Default::Table, colour: Paint::Amber)
                volumes(layout: layout)
                Display.field(label: Default::SavedIdentity, value: safe(value: identity.first), colour: Paint::SoftRed)
                Display.field(label: "Unallocated", value: amount(bytes: layout.free), colour: :light_yellow)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.planSummary(fields, span)
                identity = Array(String).from_json(fields["identity"])
                model = safe(value: identity[2]).presence || Default::UnknownModel
                path = safe(value: fields["path"])
                capacity = amount(bytes: identity[1].to_i64)
                layout = Layout.saved(fields: fields)
                device = [path.colorize(Paint::Purple).to_s, model[0, Default::PlanModelWidth], capacity.colorize(:light_yellow).to_s].join(Default::PlanGap)

                Display.heading(text: Default::PlanHeading)
                Core::Interface.field(label: Default::PlanDevice, value: device, span: span)
                Core::Interface.field(label: Default::PlanIdentity, value: safe(value: identity.first), colour: Paint::SoftRed, span: span)
                Core::Interface.field(label: Default::PlannedAction, value: layout.wipe ? Default::Reinitialise : Default::PrepareDisk, colour: Paint::Amber, span: span)
                Core::Interface.field(label: Default::PlanBoot, value: layout.boot + Default::Table, span: span)

                if layout.encryption
                    Core::Interface.field(label: Default::PlanEncryption, value: Default::PlanLuks, colour: Paint::Green, span: span)
                end

                if layout.lvm
                    Core::Interface.field(label: Default::PlanVolumes, value: Default::PlanLvm, colour: Paint::Green, span: span)
                end

                layout.volumes.each_with_index do |volume, index|
                    point = volume.point.ljust(Default::PlanMountWidth - 1).colorize(Paint::Purple)
                    kind = volume.fs.ljust(Default::PlanTypeWidth - 1).colorize(Paint::Green)
                    size = amount(bytes: volume.bytes).colorize(:light_yellow)

                    Core::Interface.field(label: index.zero? ? Default::PlanMounts : "", value: "#{point} #{kind} #{size}", span: span)
                end

                if layout.swapFile > 0
                    Core::Interface.field(label: Default::PlanSwap, value: amount(bytes: layout.swapFile), colour: :light_yellow, span: span)
                end

                if layout.free > 0
                    Core::Interface.field(label: Default::PlanFree, value: amount(bytes: layout.free), colour: :light_yellow, span: span)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.volumes(layout)
                if layout.encryption
                    Display.field(label: "Encryption", value: "Luks2", colour: Paint::Green)
                end

                if layout.lvm
                    Display.field(label: "Volumes", value: "LVM", colour: Paint::Green)
                end

                puts "\n    Mount point              File system      Size"

                layout.volumes.each do |v|
                    puts "    #{v.point.ljust(25).colorize(Paint::Purple)}#{v.fs.ljust(17).colorize(:green)}#{amount(bytes: v.bytes).colorize(:light_yellow)}"
                end

                puts

                if layout.swapFile > 0
                    Display.field(label: "Swap file", value: amount(bytes: layout.swapFile), colour: :light_yellow)
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.differences(target, expected, actual)
                Display.heading(text: actual.empty? ? Default::Recovery : Default::Changed)
                Display.field(label: "Target", value: target, colour: Paint::Purple)

                (expected.keys | actual.keys).sort.each do |point|
                    if expected[point]? == actual[point]?
                        next
                    end

                    if value = expected[point]?
                        fs, _, uuid = Array(String).from_json(value)
                        state = actual.has_key?(point) ? "Expected" : "Missing"

                        puts "    #{state.ljust(10).colorize(Paint::Amber)}#{point.ljust(15).colorize(Paint::Purple)}#{safe(value: fs).ljust(9).colorize(:green)}#{safe(value: uuid).colorize(Paint::SoftRed)}"
                    end

                    if value = actual[point]?
                        fs, _, uuid = Array(String).from_json(value)

                        puts "    #{"Mounted".ljust(10).colorize(Paint::Red)}#{point.ljust(15).colorize(Paint::Purple)}#{safe(value: fs).ljust(9).colorize(:green)}#{safe(value: uuid).colorize(Paint::SoftRed)}"
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.existingRows(disk)
                items = Discovery.nodes(item: disk)

                if items.size > 1
                    items.shift
                end

                puts Default::ExistingColumns.colorize(Paint::White)

                items.each do |item|
                    path = safe(value: item["path"])
                    detected = item[Default::SignatureKey].as_s.split.first?
                    fs = safe(value: item["fstype"].to_s.presence || detected || Default::UnknownModel)
                    size = amount(bytes: item["size"].as_i64)

                    print "    #{path.ljust(20).colorize(Paint::Purple)}#{fs.ljust(15).colorize(Paint::Green)}"
                    puts "#{size.ljust(17).colorize(:light_yellow)}#{Default::Inactive}"
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.replacement?(disk, pending)
                unless STDIN.tty? && STDOUT.tty?
                    raise ArgumentError.new(Default::ExecutionTerminal)
                end

                Display.heading(text: Default::ExistingTitle)
                device(item: disk)
                puts
                existingRows(disk: disk)
                puts
                puts Default::UnmountedNotice

                choice = recovery(actions: Default::LayoutChoices, hint: Default::ReviewNotice)

                if choice == Default::PlanChoice
                    return true
                end

                if choice == Default::KeepChoice
                    puts Default::Kept
                end

                if pending
                    puts Core::Interface.hint(text: Default::StillPending)
                end

                false
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.recovery(actions = Default::Actions, hint = nil, cancel = Default::CancelChoice)
                puts

                actions.each_with_index do |action, index|
                    puts "    #{(index + 1).to_s.colorize(Paint::Amber)}    #{action}"
                end

                if hint
                    puts
                    puts hint
                end

                print "\n  #{Default::Action.colorize(Paint::Green)} #{cancel.colorize(Paint::Amber)} "
                STDOUT.flush
                STDIN.gets.try(&.strip)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.register(target, mounts, replacing = false)
                Display.heading(text: "Existing storage")
                Display.field(label: "Target", value: target, colour: Paint::Purple)

                mounts.each do |point, value|
                    fs, _, id = Array(String).from_json(value)

                    puts "    #{point.ljust(16).colorize(Paint::Purple)}#{safe(value: fs).ljust(10).colorize(:green)}#{safe(value: id).colorize(Paint::SoftRed)}"
                end

                puts "\n    Existing files and partitions will stay unchanged."
                ask(text: replacing ? Default::Adopt : Default::Register, warning: replacing)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.clearPrevious?(target, journal)
                Display.heading(text: Default::RecoveryHeading)
                Display.field(label: "Target", value: target, colour: Paint::Purple)
                Display.field(label: "Device", value: safe(value: journal["disk"]), colour: Paint::Purple)
                Display.field(label: Default::ReasonLabel, value: Default::LockReasonShort, colour: Paint::SoftRed)
                Display.field(label: Default::RecoveryDisk, value: Default::Matched, colour: Paint::Green)
                Display.field(label: Default::RecoveryLayout, value: Default::SameLayout, colour: Paint::Green)
                puts
                puts Default::ClearExplanation
                puts Default::PlanReusable
                ask(text: Default::ClearQuestion, warning: true)
                Ism.getUserAgreement
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.interrupted(target, journal)
                failed = journal.has_key?(Default::Failure)

                puts
                puts Core::Notification.errorHeading(title: Default::RecoveryTitle, installation: true)
                puts
                Display.field(label: "Device", value: safe(value: journal["disk"]), colour: Paint::Purple)
                Display.field(label: "Target", value: safe(value: target), colour: Paint::Purple)

                if step = journal[Default::Step]?
                    Display.field(label: failed ? Default::StepLabel : Default::LastStep, value: safe(value: step), colour: Paint::Amber)
                end

                Display.field(label: Default::FailureLabel, value: safe(value: journal[Default::Failure]? || Default::NoDetail), colour: Paint::SoftRed)
                puts
                puts Default::NoChange
                puts "  #{Core::Interface.hint(text: Default::Inspect)}"
                puts
                original(journal: journal)
                ISM::Log.current.try &.notified = true
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.original(journal)
                if id = journal[Default::Session]?
                    if ISM::Log::Default::Id.matches?(id)
                        path = File.join(ISM::Log::Default::Root, ISM::Log::Default::Sessions, id, ISM::Log::Default::Output)
                        available = Core::Security.runAsSuperUser(propagate: true) { File.file?(path) && File.realpath(path) == path }

                        if available
                            puts "  #{Default::Original}#{path.colorize(Paint::Green)}"
                            return
                        end
                    end
                end

                puts Default::MissingLog.colorize(Paint::Amber)
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.waiting(device, elapsed)
                prefix = Default::LockWaiting
                width = prefix.size + device.size + Default::LockTimeWidth

                if Core::Terminal.displayWidth(text: device) == device.size && STDOUT.tty? && width < Core::Terminal.terminalSize.first
                    print "\e[1A\r\e[2K#{prefix}#{device.colorize(Paint::Purple)}  #{(Default::LockSeconds % elapsed).colorize(Paint::Amber)}\n"
                    STDOUT.flush
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.locked(device, logPath)
                puts
                puts Core::Notification.errorHeading(title: Default::LockTitle, installation: true)
                puts
                Display.field(label: "Device", value: safe(value: device), colour: Paint::Purple)
                Display.field(label: "Reason", value: Default::LockReason, colour: Paint::SoftRed)
                Display.field(label: "Step", value: Default::LockStep, colour: Paint::Amber)
                puts
                puts Default::BeforeWrite
                puts "    #{Core::Interface.hint(text: Default::Inspect)}"

                if logPath
                    puts
                    puts "#{ISM::Log::Default::Hint}#{logPath.colorize(Paint::Green)}"
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.show(path)
                target = Registry.root
                disks = Discovery.inventory

                Display.heading(text: "Storage")
                Display.field(label: "Target", value: target, colour: Paint::Purple)

                journal = Registry.read(target: target, name: Default::Journal)

                if journal
                    Display.field(label: "Status", value: "Interrupted transaction", colour: Paint::Red)
                elsif expected = Registry.read(target: target, name: Default::ActiveFile)
                    actual = Discovery.mounts(root: target)
                    status = expected == actual ? "Configured" : actual["/"]? ? "Inconsistent" : "Inactive"

                    Display.field(label: "Status", value: status, colour: status == "Configured" ? Paint::Green : Paint::Red)
                else
                    Display.field(label: "Status", value: Discovery.mounts(root: target).has_key?("/") ? "Detected" : "Unconfigured", colour: Paint::Amber)
                end

                if journal
                    original(journal: journal)
                    puts "    #{Core::Interface.hint(text: Default::RecoveryHint)}"
                elsif Registry.pending
                    puts "    #{Core::Interface.hint(text: Default::Pending)}"
                end

                if path
                    item = disks.find { |d| d["path"].as_s == path } || raise ArgumentError.new("Unknown storage device")

                    device(item: item)

                    Discovery.nodes(item: item).each do |node|
                        points = node["mountpoints"].as_a.map { |v| safe(value: v) }.join(", ")

                        puts "    #{safe(value: node["path"]).ljust(22).colorize(Paint::Purple)}#{safe(value: node["fstype"]).ljust(14).colorize(:green)}#{amount(bytes: node["size"].as_i64).ljust(14).colorize(:light_yellow)}#{points.colorize(Paint::Purple)}"
                    end
                else
                    puts "\n    Device              Model                     Size         Status"

                    disks.each do |item|
                        nodes = Discovery.nodes(item: item)
                        points = nodes.flat_map { |n| n["mountpoints"].as_a }.compact_map(&.as_s?)
                        status = points.includes?("/") ? "System disk" : points.empty? ? "Unmounted" : "Mounted"
                        model = safe(value: item["model"]).presence || Default::UnknownModel

                        puts "    #{safe(value: item["path"]).ljust(20).colorize(Paint::Purple)}#{model[0, 25].ljust(26)}#{amount(bytes: item["size"].as_i64).ljust(13).colorize(:light_yellow)}#{status.colorize(Paint::Amber)}"
                    end
                end

                puts
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
