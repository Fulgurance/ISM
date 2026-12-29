module ISM::Core::CallFilter

    alias Grants = Hash(String, Array(String))

    def self.selection(software, installer : String? = nil, restrict = false, candidate : String? = nil)
        path = File.join(software.mainDirectoryPath, D::FileName)

        unless candidate || File.info?(path, follow_symlinks: false)
            return nil
        end

        error = ArgumentError.new(D::Invalid % software.fullVersionName)
        lines = (candidate || PatchInformation.readRegular(path: path)).lines.reject(&.empty?).reverse!
        headers = D::Header.map do |name|
            unless lines.pop? == name && (value = lines.pop?) && value.starts_with?("    ")
                raise error
            end

            value.strip
        end

        release = software.getEnabledPass

        if release.empty?
            release = "Normal"
        end

        passes = Software::BuildRequirements.list(value: headers[3].strip)
        recipe = installer || software.languageInstaller.try(&.join('\n')) || PatchInformation.readRegular(path: software.requireFilePath)

        unless headers[0] == D::Version && headers[1] == D::Architecture &&
               headers[2] == Digest::SHA512.hexdigest(recipe.lines.join('\n')) &&
               !passes.empty? && passes.uniq == passes &&
               passes.all? { |pass| pass == "Normal" || software.options.any? { |entry| entry.isPass && entry.name == pass } }
            raise error
        end

        selected = Grants.new

        D::Phases.each do |phase|
            unless lines.pop? == phase
                raise error
            end

            while lines.last?.try(&.starts_with?("    command: "))
                command = lines.pop.lchop("    command: ")
                enabled = true

                unless D::Identifier.matches?(command)
                    raise error
                end

                if lines.last?.try(&.starts_with?("    option: "))
                    option = lines.pop.lchop("    option: ")

                    unless software.optionExist(optionName: option)
                        raise error
                    end

                    enabled = software.option(optionName: option)
                end

                if lines.last?.try(&.starts_with?("    passes: "))
                    subset = Software::BuildRequirements.list(value: lines.pop.lchop("    passes: ").strip)

                    if subset.empty? || subset.uniq != subset || !(subset - passes).empty?
                        raise error
                    end

                    enabled = enabled && subset.includes?(release)
                end

                unless lines.pop? == "    calls:"
                    raise error
                end

                calls = [] of String

                while lines.last?.try(&.starts_with?("        "))
                    call = lines.pop.lchop("        ")

                    unless D::Commands.includes?(call) && !calls.includes?(call)
                        raise error
                    end

                    calls << call
                end

                limited = Set(String).new

                while lines.last?.try(&.ends_with?(':')) && !lines.last.starts_with?("    command: ")
                    field = lines.pop
                    name = field.strip.rchop(':')
                    label = D::Arguments[name]?
                    row = lines.pop? || ""

                    unless label && field == "    #{name}:" && calls.includes?(name) && limited.add?(name) && row.starts_with?("        #{label}: ")
                        raise error
                    end

                    values = Software::BuildRequirements.list(value: row.partition(':')[2].strip)

                    if values.empty? || values.uniq != values || !values.all? { |v| label == "domains" ? v == "AF_UNIX" : D::ProtectionBits.has_key?(v) }
                        raise error
                    end

                    if restrict
                        calls[calls.index!(name)] = "#{name}:#{values.sort.join(',')}"
                    end
                end

                key = "#{phase}/#{command}"

                if calls.empty? || (enabled && selected.has_key?(key))
                    raise error
                end

                if enabled
                    selected[key] = calls.sort
                end
            end
        end

        unless lines.empty?
            raise error
        end

        passes.includes?(release) ? selected : nil
    rescue failure
        ISM::Error.propagate(failure)
    end

end
