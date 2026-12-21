module ISM

    class Software

        class SecurityMap

            include ISM::Core::Data::Exportable

            getter defaultConfiguration : Software::SecurityDefaultConfiguration
            getter descriptors : Array(Software::SecurityDescriptor)

            @[Core::Data::Ignore]
            @targets = Hash(Tuple(String?, String), Software::SecurityDescriptor).new

            @[Core::Data::Ignore]
            @patterns = Array(Tuple(Regex, Software::SecurityDescriptor)).new

            def self.fromData(content : String, source : String)
                return fromData(Core::FieldInf.new(content, source).securityMap)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def writeData(io : IO, depth : Int32 = 0)
                native = String.build { |buffer| super(buffer, 0) }
                Core::FieldInf.new(native, self.class.name).writeSecurityMap(io)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def initialize( @defaultConfiguration = Software::SecurityDefaultConfiguration.new,
                            @descriptors = Array(Software::SecurityDescriptor).new)
                indexDescriptors
            end

            def self.loadConfiguration(path = String.new)
                return readData(path)

                rescue exception
                ISM::Error.show(className: "ISM::Software::SecurityMap",
                                functionName: "loadConfiguration",
                                errorTitle: ISM::Error::Default::ExecutionTitle,
                                error: "Failed to read #{path}",
                                exception: exception)
            end

            def self.fromData(document : Core::Data)
                document.validateSections("DEFAULT_CONFIGURATION", "DESCRIPTORS")
                map = new
                map.loadData(document)
                map.indexDescriptors
                return map
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Literal targets take precedence, followed by patterns in declaration order.
            def descriptor(path : String, realPath : String) : Software::SecurityDescriptor
                type = File.info(realPath, follow_symlinks: false).directory? ? "directory" : "file"
                selected = matchingDescriptor(path: path, type: type)

                if selected
                    return selected[0]
                end

                directory = type == "directory"
                return Software::SecurityDescriptor.new( type: type,
                                                        user: (directory ? @defaultConfiguration.directoryUser : @defaultConfiguration.fileUser),
                                                        group: (directory ? @defaultConfiguration.directoryGroup : @defaultConfiguration.fileGroup),
                                                        mode: (directory ? @defaultConfiguration.directoryMode : @defaultConfiguration.fileMode),
                                                        capabilities: (directory ? nil : @defaultConfiguration.capabilities),
                                                        acl: (directory ? @defaultConfiguration.acl : SecurityAcl.new(@defaultConfiguration.acl.permissions)),
                                                        selinux: @defaultConfiguration.selinux)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Ranks an exact rule above a pattern for paths shared by installed software.
            def matchingDescriptor(path : String, type : String) : Tuple(Software::SecurityDescriptor, Int32)?
                path = path.squeeze("/")
                entry = @targets[{type, path}]? || @targets[{nil, path}]?

                if entry
                    return {entry, 2}
                end

                @patterns.each do |matcher, candidate|
                    if candidate.type == type && matcher.matches?(path)
                        return {candidate, 1}
                    end
                end

                return nil
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            def exactTarget(entry : Software::SecurityDescriptor) : String?
                case entry.target
                when Software::SecurityDescriptor::Default::SourcesPathEntryName
                    return "/#{ISM::Path::SourcesDirectory.rstrip('/')}"
                when Software::SecurityDescriptor::Default::ToolsPathEntryName
                    return "/#{ISM::Path::ToolsDirectory.rstrip('/')}"
                else
                    target = entry.target

                    if target && target.matches?(/[*?]/)
                        return nil
                    end
                    return target
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            protected def indexDescriptors
                @targets.clear
                @patterns.clear
                validateMode(@defaultConfiguration.fileMode)
                validateMode(@defaultConfiguration.directoryMode)
                if {@defaultConfiguration.fileUser, @defaultConfiguration.fileGroup,
                    @defaultConfiguration.directoryUser, @defaultConfiguration.directoryGroup}.any?(&.empty?)
                    raise ArgumentError.new("Missing default owner or group")
                end

                selectors = Set(Tuple(String?, String)).new

                @descriptors.each do |entry|
                    target = exactTarget(entry)
                    selector = target || entry.target

                    if !selector || (entry.type && !entry.type.in?("file", "directory"))
                        raise ArgumentError.new("Expected a security map target and a valid entry type")
                    end
                    if !selector.starts_with?('/') || selector.split('/').any? { |part| part.in?(".", "..") } || selector.includes?('\0')
                        raise ArgumentError.new("Invalid security map path #{selector.inspect}")
                    end
                    if !selectors.add?({entry.type, selector})
                        raise ArgumentError.new("Repeated security map selector #{selector.inspect}")
                    end

                    validateMode(entry.mode)
                    if entry.user.empty? || entry.group.empty?
                        raise ArgumentError.new("Missing owner or group for #{selector}")
                    end
                    if entry.type == "directory" && !entry.capabilities.to_s.empty?
                        raise ArgumentError.new("File capabilities require a regular file")
                    end
                    if entry.type == "file" && !entry.acl.defaultChildPermissions.empty?
                        raise ArgumentError.new("Default child permissions require a directory")
                    end

                    if target
                        @targets[{entry.type, target}] = entry
                    else
                        unless entry.type
                            raise ArgumentError.new("Patterns require an entry type")
                        end
                        @patterns << {compilePattern(selector), entry}
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            private def validateMode(mode : String)
                unless /\A[0-7]{3,4}\z/.matches?(mode)
                    raise ArgumentError.new("Expected an octal security mode, got #{mode.inspect}")
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            # Match complete paths. A whole ** component can consume zero or more components.
            private def compilePattern(pattern : String) : Regex
                expression = String.build do |io|
                    io << "\\A"
                    pattern.split('/')[1..].each do |component|
                        if component == "**"
                            io << "(?:/[^/]+)*"
                            next
                        end
                        if component.includes?("**")
                            raise ArgumentError.new("** must occupy a complete path component")
                        end
                        io << '/'
                        component.each_char do |character|
                            case character
                            when '*'; io << "[^/]*"
                            when '?'; io << "[^/]"
                            else; io << Regex.escape(character.to_s)
                            end
                        end
                    end
                    io << "\\z"
                end
                return Regex.new(expression)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end

    end

end
