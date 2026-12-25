module ISM
    class Software
        module Publication
            @@transitions = Hash(Tuple(String, String), String).new

            def self.stages(software : Information)
                result = Hash(Tuple(String, String), String).new
                lines = software.resources["BOOTSTRAP"]? || return result

                unless software.declarations("COMPONENTS").has_key?("Bootstrap") && lines.size == Default::Stages.size * 2
                    raise ArgumentError.new(Default::Invalid % software.fullName)
                end

                Default::Stages.each_with_index do |stage, index|
                    entry = Default::Stage.match(lines[2 * index])
                    reference = Default::Reference.match(lines[2 * index + 1])

                    unless entry && entry[1] == stage && reference
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end

                    dependency = Information::Parser.parseDependencyDescriptor(descriptor: reference[1])
                    key = {dependency.fullName, dependency.getEnabledPass}

                    if result.has_key?(key) || (stage != Default::Stages.first && dependency.fullName != software.fullName)
                        raise ArgumentError.new(Default::Invalid % software.fullName)
                    end

                    result[key] = stage
                end

                result
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.plan(software)
                @@transitions.clear

                if Ism.settings.rootPath == "/" || Ism.targetSystemInformation.crossToolchainFullyBuilt || software.empty?
                    return
                end

                owner = provider(key: Default::Bootstrap)
                bindings = stages(software: owner)
                order = -1

                if bindings.empty?
                    raise ArgumentError.new(Default::Invalid % owner.fullName)
                end

                software.each do |item|
                    if stage = bindings[{item.fullName, item.getEnabledPass}]?
                        rank = Default::Stages.index(stage).not_nil!
                        identity = {item.fullVersionName, item.getEnabledPass}

                        if rank <= order || (item.fullName == owner.fullName && item.fullVersionName != owner.fullVersionName)
                            raise ArgumentError.new(Default::Invalid % item.fullVersionName)
                        end

                        order = rank
                        @@transitions[identity] = stage
                    end
                end
            rescue failure
                ISM::Error.propagate(failure)
            end

            def self.transition(software : Information)
                @@transitions.delete({software.fullVersionName, software.getEnabledPass})
            rescue failure
                ISM::Error.propagate(failure)
            end
        end

        private def bootstrapTransition
            stage = Publication.transition(software: @information)

            if stage.nil? || File.realpath(rootPath) == "/"
                return
            end

            case stage
            when "CrossToolchain"
                unless File.info?(File.join(rootPath, "bin/sh")).try { |info| info.file? && (info.permissions.value & 0o111) != 0 }
                    raise IO::Error.new("Target shell unavailable for bootstrap")
                end
                recordHandleChroot
            when "Chroot"
                unless handleChroot && passEnabled
                    raise ArgumentError.new(Default::Refused)
                end
                prepareChrootFileSystem
            when "NativeToolchain"
                unless handleChroot && !passEnabled && File.info?(File.join(rootPath, "usr/bin/cc")).try { |info| info.file? && (info.permissions.value & 0o111) != 0 }
                    raise IO::Error.new("Native toolchain unavailable for bootstrap completion")
                end
                recordCrossToolchainAsFullyBuilt
            end
        rescue failure
            ISM::Error.propagate(failure)
        end
    end
end
