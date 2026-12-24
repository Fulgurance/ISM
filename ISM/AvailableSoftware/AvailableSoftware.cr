module ISM
    class AvailableSoftware

        getter port : String
        getter name : String
        @versions : Array(Software::Information)
        @loader : Proc(Array(Software::Information))?

        def deferVersions(&loader : -> Array(Software::Information))
            @loader = loader
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def versions : Array(Software::Information)
            if loader = @loader
                @versions = loader.call
                @loader = nil
            end
            @versions
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def initialize(@port = String.new, @name = String.new, @versions = Array(Software::Information).new)
        end

        def fullName : String
            return "@#{@port}:#{@name}"

            rescue exception
                ISM::Error.report(exception)
        end

        # Keep the cache local to this catalogue snapshot, including filtered catalogues.
        @ranges : Hash(String, Array(Software::Information))?

        def getVersionsByCondition(condition : String) : Array(Software::Information)
            ranges = @ranges ||= Hash(String, Array(Software::Information)).new

            if ranges.size >= 128 && !ranges.has_key?(condition)
                ranges.clear
            end
            (ranges[condition] ||= matchRange(condition)).dup
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        private def matchRange(condition : String) : Array(Software::Information)
            entries = versions

            if first = entries.first?
                return first.history.select(entries, condition)
            end

            entries
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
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
                return (returnGreatest ? installedOnes.max_by {|entry| entry.versionRank} : installedOnes.min_by {|entry| entry.versionRank})
            else
                if temp.empty?
                    return Software::Information.new
                else
                    return (returnGreatest ? temp.max_by {|entry| entry.versionRank} : temp.min_by {|entry| entry.versionRank})
                end
            end


            rescue exception
                ISM::Error.report(exception)
        end

        def greatestVersion(condition=String.new) : Software::Information
            if versions.size > 0
                if condition == "" || condition == ">=0.0.0"
                    return versions.max_by {|entry| entry.versionRank}
                else
                    return getVersionByCondition(condition: condition, returnGreatest: true, prioritizeInstalledVersion: true)
                end
            end

            return Software::Information.new

            rescue exception
                ISM::Error.report(exception)
        end

    end
end
