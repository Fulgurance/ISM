module ISM::Software::BuildRequirements

    alias D = Default
    alias Rule = Hash(String, String)

    def self.list(value : String)
        items = value.split(D::Separator)

        unless items.uniq == items && items.all? { |item| D::Token.matches?(item) }
            raise ArgumentError.new(D::InvalidList % value)
        end

        items
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.bytes(value : String)
        match = D::Size.match(value) || raise ArgumentError.new(D::InvalidSize)
        scale = match[2] == D::GiB ? 1024_i64**3 : 1024_i64**2

        match[1].to_i64 * scale
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.parse(software)
        result = [] of Rule
        lines = software.resources[D::Section]?

        unless lines
            return result
        end

        invalid = ArgumentError.new(D::Invalid % software.fullVersionName)
        rule = Rule.new

        lines.each do |line|
            if line.empty?
                rule = Rule.new
                next
            end

            match = D::Field.match(line) || raise invalid
            key = match[1]
            value = match[2]

            if rule.has_key?(key)
                raise invalid
            end

            case key
            when D::Memory, D::Minimum
                bytes(value: value)
            when D::Maximum
                unless CommandLine::Settings::Default::JobNumber.matches?(value)
                    raise invalid
                end
            when D::Linkers
                drivers = list(value: value)

                if drivers.empty? || !(drivers - D::Drivers.keys).empty?
                    raise invalid
                end
            when D::Mode
                unless D::Modes.includes?(value)
                    raise invalid
                end
            when D::Option
                unless software.options.any? { |item| !item.isPass && item.name == value }
                    raise invalid
                end
            when D::Passes
                unless list(value: value).all? { |name| software.options.any? { |item| item.isPass && item.name == name } }
                    raise invalid
                end
            when D::Phases
                unless (list(value: value) - LocalTools::Default::Phases).empty?
                    raise invalid
                end
            else
                raise invalid
            end

            if rule.empty?
                result << rule
            end

            rule[key] = value
        end

        if result.empty? || result.any? { |item| (item.keys & D::Limits).empty? }
            raise invalid
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    def self.active(software, phase : String, rules = parse(software: software))
        rules.select do |item|
            (!item.has_key?(D::Option) || software.option(optionName: item[D::Option])) &&
                (!item.has_key?(D::Passes) || list(value: item[D::Passes]).includes?(software.getEnabledPass)) &&
                (!item.has_key?(D::Phases) || list(value: item[D::Phases]).includes?(phase))
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

end
