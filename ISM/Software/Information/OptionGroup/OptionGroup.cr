module ISM
    class Software
        class Information
            # Describes one set of selectable options. A nil maximum means unlimited.
            # Example: Python can require at least one interpreter and allow both.
            class OptionGroup

                def_clone

                getter name : String
                getter defaultOption : String
                getter minimum : Int32
                getter maximum : Int32?
                getter options : Array(String)

                def initialize(@name, @defaultOption, @minimum, @maximum, @options)
                end

                # Read one declaration and reject incomplete or ambiguous definitions.
                # Example: a default must belong to the declared group.
                def self.parse(lines : Array(String), path : String, number : Int32,
                               available : Array(Option), previous : Array(OptionGroup)) : OptionGroup
                    error = ArgumentError.new(Default::InvalidGroup % {path, number})

                    hasDefault = lines[1]?.try(&.starts_with?(Default::Fallback))

                    start = hasDefault ? 2 : 1

                    if lines.size < start + 4 || lines[start + 2] != Default::Members
                        raise error
                    end

                    name = field(lines[0], Default::Header, error)
                    fallback = hasDefault ? field(lines[1], Default::Fallback, error) : String.new

                    minimum = field(lines[start], Default::Minimum, error)
                    maximum = field(lines[start + 1], Default::Maximum, error)
                    members = lines[(start + 3)..].map { |line| field(line, Default::Member, error) }

                    if name.empty? || previous.any? { |group| group.name == name } || members.uniq != members
                        raise error
                    end

                    if !fallback.empty? && !members.includes?(fallback)
                        raise error
                    end

                    members.each do |member|
                        if !available.any? { |option| option.name == member && !option.isPass } ||
                           previous.any? { |group| group.options.includes?(member) }
                            raise error
                        end
                    end

                    lower = minimum.to_i?
                    upper = maximum.to_i?

                    if !Default::Number.matches?(minimum) || !lower || lower > members.size
                        raise error
                    end

                    if maximum != Default::Unlimited
                        if !Default::Number.matches?(maximum) || !upper || upper < 1 || upper < lower || upper > members.size
                            raise error
                        end
                    end

                    return new(name, fallback, lower, upper, members)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def self.field(line : String, prefix : String, error : ArgumentError) : String
                    if !line.starts_with?(prefix)
                        raise error
                    end

                    return line.lchop(prefix).strip
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Preserve the same indentation when saving an installation or settings.
                def lines : Array(String)
                    result = ["#{Default::Header}#{@name}"]

                    unless @defaultOption.empty?
                        result << "#{Default::Fallback} #{@defaultOption}"
                    end
                    result << "#{Default::Minimum}#{@minimum}"
                    result << "#{Default::Maximum}#{maximumText}"
                    result << Default::Members

                    @options.each do |member|
                        result << "#{Default::Member}#{member}"
                    end

                    return result
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def maximumText : String
                    return @maximum.try { |limit| limit.to_s } || Default::Unlimited
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def selection(requested : Set(String), software : Information) : Array(String)
                    selected = @options.select { |member| requested.includes?(member) }

                    unless selected.empty?
                        return selected
                    end
                    unless @defaultOption.empty?
                        return [@defaultOption]
                    end
                    if @minimum == 0
                        return selected
                    end

                    automaticOptions(software).first(@minimum)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Rank only a single common dependency whose version constraint varies.
                # Companion requirements must also be satisfiable for this option.
                def automaticOptions(software : Information) : Array(String)
                    branches = @options.map do |name|
                        option = software.options.find { |item| item.name == name }.not_nil!.clone
                        option.active = true

                        (option.dependencies(allowDeepSearch: true) + option.buildRequirements).group_by(&.fullName)
                    end

                    common = branches.first.keys.select do |key|
                        branches.all? { |branch| branch.has_key?(key) } &&
                            branches.map { |branch| branch[key].map(&.versionDescriptor).sort }.uniq.size > 1
                    end

                    unless common.size == 1
                        return [] of String
                    end

                    shared = (software.dependencies(unsorted: true) + software.buildRequirements).reject(&.passEnabled).group_by(&.fullName)

                    ranked = [] of Tuple(Int32, String)

                    branches.each_with_index do |branch, index|
                        version = nil

                        compatible = branch.all? do |key, requirements|
                            available = Ism.getAvailableSoftware(key)
                            candidates = available.versions.reject { |release| Ism.blocked?(release) }

                            if mandatory = shared[key]?
                                requirements = requirements + mandatory
                            end
                            requirements.each do |dependency|
                                candidates = DependencyGraph.matches(AvailableSoftware.new(versions: candidates), dependency.versionDescriptor)
                                candidates = candidates.select { |release| dependency.options.all? { |name| release.optionExist(name) } }
                            end
                            if key == common.first
                                version = candidates.max_of? { |release| release.versionRank }
                            end
                            !candidates.empty?
                        end

                        if compatible && (resolved = version)
                            ranked << {resolved, @options[index]}
                        end
                    end
                    ranked.sort_by!(&.first).reverse!
                    if ranked.size > @minimum && ranked[@minimum - 1][0] == ranked[@minimum][0]
                        return [] of String
                    end
                    ranked.map(&.last)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def conflict(software : String, selected : Array(String)) : String?
                    if selected.empty? && @minimum > 0 && @defaultOption.empty?
                        return Default::MissingSelection % {software, @name, @options.join(", ")}
                    end
                    if selected.size < @minimum || selected.size > (@maximum || @options.size)
                        return Default::InvalidSelection % {software, @minimum, maximumText, @name, selected.size}
                    end

                    return nil
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
