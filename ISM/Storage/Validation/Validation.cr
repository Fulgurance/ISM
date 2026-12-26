module ISM
    module Storage
        module Validation
            def self.proposal(expected)
                detected = Registry.pending

                unless expected == detected
                    mismatch(reason: Default::ProposalChanged, expected: Digest::SHA256.hexdigest(expected.to_json),
                             detected: Digest::SHA256.hexdigest(detected.to_json))
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.registration(target, fields)
                detected = Registry.registration(target: target)
                expected = fields[Default::Registration]?

                unless expected == detected
                    mismatch(reason: Default::RegistrationChanged, expected: expected, detected: detected)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.vacant(target)
                unless Discovery.vacant(target: target)
                    mismatch(reason: Default::TargetChanged, expected: Default::TargetState,
                             detected: {mounted: Discovery.mounted(target: target), empty: Dir.empty?(target)})
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.mismatch(reason, expected, detected)
                ISM::Log.current.try &.diagnostic(report: Default::TargetDifference % {Registry.root, reason, expected.to_json, detected.to_json})

                raise ArgumentError.new(reason)
            rescue failure
                ISM::Error.propagate(failure)
            end

            # Keep each complete tree in the protected session log, outside terminal output.
            private def self.snapshot(label, disk)
                session = ISM::Log.current

                if session && disk
                    lines = disk.to_pretty_json.lines

                    lines.each_slice(120) do |chunk|
                        session.diagnostic(report: label + "\n" + chunk.join("\n"))
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.index(disk)
                result = Hash(String, JSON::Any).new

                if disk
                    Discovery.nodes(item: disk).each do |entry|
                        result[entry["path"].as_s] = entry
                    end
                end

                result
            rescue failure
                ISM::Error.propagate(failure)
            end

            private def self.differences(expected, detected)
                before = index(disk: expected)
                after = index(disk: detected)
                reasons = Set(String).new

                (before.keys | after.keys).each do |path|
                    left = before[path]?.try(&.as_h) || Hash(String, JSON::Any).new
                    right = after[path]?.try(&.as_h) || Hash(String, JSON::Any).new

                    (left.keys | right.keys).each do |key|
                        if key == Default::SignatureKey && !right.has_key?(key) && !right.empty?
                            next
                        end

                        if key == Default::Children || (left.has_key?(key) == right.has_key?(key) && left[key]? == right[key]?)
                            next
                        end

                        reason = case key
                                 when .in?(Default::ActiveProperties)
                                     Default::ActivityChanged
                                 when .in?(Default::DeviceProperties)
                                     path == expected.try(&.["path"].as_s) ? Default::DiskChanged : Default::GeometryChanged
                                 when .in?(Default::LayoutProperties)
                                     Default::GeometryChanged
                                 when .in?(Default::FilesystemProperties)
                                     Default::SignaturesChanged
                                 else
                                     Default::InventoryChanged
                                 end

                        reasons.add(reason)
                        ISM::Log.current.try &.diagnostic(report: Default::Difference % {path, key, left[key]?.to_json, right[key]?.to_json})
                    end
                end

                reasons
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.compare(expected, detected, fields)
                identity = Discovery.identity(item: detected)

                unless fields["identity"] == identity
                    mismatch(reason: Default::DiskChanged, expected: fields["identity"], detected: identity)
                end

                digest = Digest::SHA256.hexdigest(detected.to_json)

                unless expected == detected && fields["snapshot"] == digest
                    mismatch(reason: Default::InventoryChanged, expected: fields["snapshot"], detected: digest)
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.inspectDisk(fields, phase, &)
                path = fields["path"]
                original = fields[Default::InitialKey]? || raise ArgumentError.new(Default::MissingInventory)
                expected = JSON.parse(original)

                unless fields["snapshot"] == Digest::SHA256.hexdigest(original)
                    raise ArgumentError.new(Default::ProposalChanged)
                end

                disks = Discovery.inventory
                detected = disks.find { |entry| entry["path"].as_s == path }
                disk = Discovery.select(path: path, disks: disks)

                yield disk, expected
            rescue failure
                ISM::Log.current.try &.diagnostic(report: "#{Default::StorageCheck} | #{phase} | #{path}")
                snapshot(label: Default::ExpectedInventory, disk: expected)
                snapshot(label: Default::DetectedInventory, disk: detected)

                if expected && detected
                    reasons = differences(expected: expected, detected: detected)

                    if failure.message == Default::InventoryChanged && !reasons.empty?
                        reason = [Default::DiskChanged, Default::GeometryChanged, Default::SignaturesChanged, Default::ActivityChanged].find { |entry| reasons.includes?(entry) }

                        raise ArgumentError.new(reason || Default::InventoryChanged)
                    end
                end

                ISM::Error.propagate(failure)
            end
        end
    end
end
