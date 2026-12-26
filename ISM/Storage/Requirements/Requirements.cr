module ISM
    module Storage
        module Requirements
            def self.filesystems
                if Ism.planningRoot && (pending = Registry.pending)
                    if Ism.readOnly
                        layout = Layout.saved(fields: pending)
                    else
                        _, layout = Transaction.inspectPlan(fields: pending)
                    end

                    return layout.volumes.map(&.fs).select { |fs| Default::FileSystems.has_key?(fs) }.uniq
                end

                mounts = Registry.read(target: Registry.root, name: Default::ActiveFile)

                unless mounts
                    return [] of String
                end

                mounts.values.compact_map do |entry|
                    type = Array(String).from_json(entry).first

                    Default::FileSystems.keys.find { |fs| fs.downcase == type || fs == "Fat32" && type == "vfat" }
                end.uniq
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.layers(layout)
                result = Hash(String, String).new

                if layout.encryption
                    result[Default::Encryption] = "required"
                end

                if layout.lvm
                    result[Default::Lvm] = "required"
                end

                result
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def self.review(layout)
                names = layout.volumes.map(&.fs).uniq.select { |fs| Default::FileSystems.has_key?(fs) }

                Core::Display.field(label: Default::Role, value: names.join(", "), colour: :green)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end
        end
    end
end
