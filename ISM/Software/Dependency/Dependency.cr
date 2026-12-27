module ISM
    class Software
        class Dependency

            def_clone


            # Set on cloned planning edges only. Both roles can refer to the same release.
            property buildOnly = false
            property providerVersion = String.new
            property port : String
            property name : String
            property options : Array(String)

            def initialize( @port = String.new,
                            @name = String.new,
                            @version = String.new,
                            @options = Array(String).new)
            end

            def type : String
                return information.type
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def getEnabledPass : String
                @options.each do |option|
                    if option.starts_with?(/Pass[0-9]/)
                        return option
                    end
                end

                return String.new

                rescue exception
                    ISM::Error.report(exception)
            end

            def passEnabled : Bool
                @options.each do |option|
                    if Software::Option.isPassName(option)
                        return true
                    end
                end

                return false

                rescue exception
                    ISM::Error.report(exception)
            end



            def fullName : String
                return "@#{@port}:#{@name}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def fullVersionName : String
                return "#{fullName}-#{version}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def versionDescriptor : String
                return @version
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def version=(@version)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def versionName
                return "#{@name}-#{version}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def version
                unless @providerVersion.empty?
                    return @providerVersion
                end
                return Ism.securityVersion(dependency: self)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def requiredVersion : String
                return @version
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            #Unique identifier for dependency calculation
            def hiddenName : String
                return hiddenName(version)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Builds the package key using a version the resolver already selected.
            # Example: version 1.2.0 with Pass1 becomes @port:name-1.2.0-Pass1.
            def hiddenName(resolvedVersion : String) : String
                passName = getEnabledPass

                if !passName.empty?
                    return "#{fullName}-#{resolvedVersion}-#{passName}"
                end

                return "#{fullName}-#{resolvedVersion}"
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def information : Software::Information
                return information(version)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Loads metadata for a previously resolved version and applies the requested options.
            # Example: information("1.2.0") loads that exact release.
            def information(resolvedVersion : String, deferGroups : Bool = false) : Software::Information
                if resolvedVersion.empty?
                    return Information.new
                end

                dependencyInformation = Ism.getSoftwareInformation("#{fullName}-#{resolvedVersion}")

                if dependencyInformation.isValid

                    @options.each do |option|
                        if deferGroups && dependencyInformation.optionGroups.any? { |group| group.options.includes?(option) }
                            next
                        end

                        dependencyInformation.enableOption(option)
                    end

                else
                    dependencyInformation = Software::Information.new(port: @port, name: @name, version: @version)
                end

                return dependencyInformation

                rescue exception
                    ISM::Error.report(exception)
            end

            # Returns the installed file records for this dependency's version and pass.
            # Example: a dependency that has not been installed returns an empty list.
            def installedFiles : Array(Software::Information::InstalledFile)
                key = hiddenName

                Ism.installedSoftwares.each do |software|
                    if software.hiddenName == key
                        return software.installedFiles
                    end
                end

                return Array(Software::Information::InstalledFile).new

                rescue exception
                    ISM::Error.report(exception)
            end

            def dependencies(allowDeepSearch = false) : Array(Software::Dependency)
                return information.dependencies(allowDeepSearch)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def stagingPath : String
                return information.stagingPath
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def requireFilePath : String
                return information.requireFilePath
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def filePath : String
                return information.filePath
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def == (other : Software::Dependency) : Bool
                return hiddenName == other.hiddenName &&
                version == other.version &&
                @options == other.options
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
