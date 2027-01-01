class ISM::Mirror
    def self.selection(software)
        result = Hash(String, Bool).new
        rows = software.resources[Default::Section]?.try(&.dup) || [] of String
        seen = Set(String).new
        error = Default::Invalid % software.fullVersionName

        until rows.empty?
            fields = Hash(String, String).new

            until rows.empty?
                match = rows.first.match(Default::Entry) || raise ArgumentError.new(error)

                if match[1] == "file" && !fields.empty?
                    break
                end

                if fields.has_key?(match[1]) || (fields.empty? && match[1] != "file")
                    raise ArgumentError.new(error)
                end

                fields[match[1]] = match[2]

                rows.shift
            end

            file = fields["file"]
            extract = fields.fetch("extract", "false")
            option = fields["option"]?
            passes = fields["passes"]?.try { |value| Software::BuildRequirements.list(value: value) } || [] of String

            unless Default::FilePattern.matches?(file) && file != Software::Default::SourcesArchiveName && file != software.archiveName &&
                   seen.add?(file) && (extract != "true" || file.ends_with?(Default::Xz)) && extract.in?("true", "false") && (!option || software.optionExist(optionName: option)) &&
                   passes.all? { |name| software.options.any? { |entry| entry.isPass && entry.name == name } }
                raise ArgumentError.new(error)
            end

            if (passes.empty? || passes.includes?(software.getEnabledPass)) && (!option || software.option(optionName: option))
                result[file] = extract == "true"
            end
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end
end
