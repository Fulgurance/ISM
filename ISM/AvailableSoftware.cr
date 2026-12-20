module ISM

    class AvailableSoftware

        getter port : String
        getter name : String
        @versions : Array(Software::Information)
        @loader : Proc(Array(Software::Information))?

        def deferVersions(&loader : -> Array(Software::Information))
            @loader = loader
        end

        def versions : Array(Software::Information)
            if loader = @loader
                @versions = loader.call
                @loader = nil
            end
            @versions
        end

        def initialize(@port = String.new, @name = String.new, @versions = Array(Software::Information).new)
        end

        # Cache catalogue versions only. Request constraints can be arbitrary.
        @parsedVersions : Hash(String, SemanticVersion)?

        private def parsedVersion(version : String) : SemanticVersion
            versions = @parsedVersions ||= Hash(String, SemanticVersion).new
            versions[version] ||= SemanticVersion.parse(version)
        end

        def fullName : String
            return "@#{@port}:#{@name}"

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "fullName",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def includeComparators(request : String) : Bool
            return request.includes?("<") || request.includes?(">")

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "includeComparators",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def greaterComparator(request : String) : Bool
            return request[0] == '>' && request[1] != '='

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "greaterComparator",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def lessComparator(request : String) : Bool
            return request[0] == '<' && request[1] != '='

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "lessComparator",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def greaterOrEqualComparator(request : String) : Bool
            return request[0..1] == ">="

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "greaterOrEqualComparator",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def lessOrEqualComparator(request : String) : Bool
            return request[0..1] == "<="

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "lessOrEqualComparator",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        private def intervalComparator(request : String) : Bool
            #EXEMPLE: ">=5.0.0 ~ <6.0.0"
            separator = request.includes?(" ~ ")
            comparators = false

            if separator
                startCondition = request.split(" ~ ")[0]
                endCondition = request.split(" ~ ")[1]
                comparators = ( (greaterComparator(startCondition) || greaterOrEqualComparator(startCondition)) && (lessComparator(endCondition) || lessOrEqualComparator(endCondition)) )
            else
                return false
            end

            return (separator && comparators)

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "intervalComparator",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Keep the cache local to this catalogue snapshot, including filtered catalogues.
        @ranges : Hash(String, Array(Software::Information))?

        def getVersionsByCondition(condition : String) : Array(Software::Information)
            ranges = @ranges ||= Hash(String, Array(Software::Information)).new
            ranges.clear if ranges.size >= 128 && !ranges.has_key?(condition)
            (ranges[condition] ||= matchRange(condition)).dup
        end

        private def matchRange(condition : String) : Array(Software::Information)

            temp = Array(Software::Information).new

            if intervalComparator(condition)

                startCondition = condition.split(" ~ ")[0]
                endCondition = condition.split(" ~ ")[1]

                startVersion = startCondition.tr("><=","")
                endVersion = endCondition.tr("><=","")

                startSemanticVersion = SemanticVersion.parse(startVersion)
                endSemanticVersion = SemanticVersion.parse(endVersion)

                firstConditionFulfilledArray = Array(Software::Information).new

                versions.each do |entry|

                    if greaterComparator(startCondition) && parsedVersion(entry.version) > startSemanticVersion ||
                        lessComparator(startCondition) && parsedVersion(entry.version) < startSemanticVersion ||
                        greaterOrEqualComparator(startCondition) && parsedVersion(entry.version) >= startSemanticVersion ||
                        lessOrEqualComparator(startCondition) && parsedVersion(entry.version) <= startSemanticVersion

                        firstConditionFulfilledArray.push(entry)
                    end

                end

                firstConditionFulfilledArray.each do |software|

                    if greaterComparator(endCondition) && parsedVersion(software.version) > endSemanticVersion ||
                        lessComparator(endCondition) && parsedVersion(software.version) < endSemanticVersion ||
                        greaterOrEqualComparator(endCondition) && parsedVersion(software.version) >= endSemanticVersion ||
                        lessOrEqualComparator(endCondition) && parsedVersion(software.version) <= endSemanticVersion

                        temp.push(software)
                    end

                end

            else

                version = condition.tr("><=","")
                semanticVersion = SemanticVersion.parse(version)

                if greaterComparator(condition)
                    temp = versions.select {|entry| parsedVersion(entry.version) > semanticVersion}
                elsif lessComparator(condition)
                    temp = versions.select {|entry| parsedVersion(entry.version) < semanticVersion}
                elsif greaterOrEqualComparator(condition)
                    temp = versions.select {|entry| parsedVersion(entry.version) >= semanticVersion}
                elsif lessOrEqualComparator(condition)
                    temp = versions.select {|entry| parsedVersion(entry.version) <= semanticVersion}
                else
                    temp = Array(Software::Information).new
                end

            end

            return temp

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "matchRange",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def getVersionByCondition(condition : String, returnGreatest = true, prioritizeInstalledVersion = true) : Software::Information

            temp = getVersionsByCondition(condition)

            installedOnes = Array(Software::Information).new

            if prioritizeInstalledVersion

                temp.each do |software|
                    if Ism.softwareIsInstalled(software)
                        installedOnes.push(software)
                    end
                end
            end

            if !installedOnes.empty?
                return (returnGreatest ? installedOnes.max_by {|entry| parsedVersion(entry.version)} : installedOnes.min_by {|entry| parsedVersion(entry.version)})
            else
                if temp.empty?
                    return Software::Information.new
                else
                    return (returnGreatest ? temp.max_by {|entry| parsedVersion(entry.version)} : temp.min_by {|entry| parsedVersion(entry.version)})
                end
            end


            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "getVersionByCondition",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def greatestVersion(condition=String.new) : Software::Information
            if versions.size > 0
                if condition == "" || condition == ">=0.0.0"
                    return versions.max_by {|entry| parsedVersion(entry.version)}
                elsif !includeComparators(condition) && condition != ""
                    versions.each do |software|
                        if software.version == condition.lchop('=')
                            return software
                        end
                    end
                else
                    return getVersionByCondition(condition: condition, returnGreatest: true, prioritizeInstalledVersion: true)
                end
            end

            return Software::Information.new

            rescue exception
                ISM::Error.show(className: "ISM::AvailableSoftware",
                                functionName: "greatestVersion",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

    end

end
