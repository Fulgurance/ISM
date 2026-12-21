module ISM

    module Core

        module Notification

            # Show catalogue rules only. This command never reads permissions from the live system.
            def self.securityMap(software : ISM::Software::Information, map : ISM::Software::SecurityMap)
                SecurityMapDisplay.new(map: map).show(software: software)
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

            module CatalogueDisplay
                extend self

                module Default

                    Control = /[[:cntrl:]]/

                end

                # Keep terminal control characters in metadata visible as escaped text.
                private def printable(value : String) : String
                    if CatalogueDisplay::Default::Control.matches?(value)
                        return value.inspect
                    end

                    return value
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def columns : Int32
                    return Notification.outputTerminalSize.first
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Colour each part of the title on the same background as installation separators.
                def title(software : ISM::Software::Information)
                    port = printable(ISM::Port.displayName(name: software.port))
                    name = printable(software.name)
                    version = printable(software.version)
                    label = "#{port}:#{name} /#{version}/"

                    if !Terminal.supportsAnimation || !Colorize.enabled?
                        puts label
                        return
                    end

                    background = Colour::Default::TitleBackground
                    width = columns - 2

                    if !Terminal.supports256Colours || Terminal.displayWidth(text: label) > width
                        ink = Terminal.supports256Colours ? Colour::Default::White : :black

                        Display.wrap(label, Math.max(2, width)).each do |line|
                            puts " #{Terminal.padded(text: line, width: Math.max(2, width)).colorize(ink).back(background)}"
                        end
                        return
                    end

                    padding = width - Terminal.displayWidth(text: label)
                    print " "
                    portColour = port.starts_with?(ISM::Port::Default::LocalPrefix) ? Colour::Default::PortName : Colour::Default::Red
                    print port.colorize(portColour).back(background)
                    print ":".colorize(Colour::Default::White).back(background)
                    print name.colorize(Colour::Default::Green).back(background)
                    print " /".colorize(Colour::Default::White).back(background)
                    print version.colorize(Colour::Default::SoftwareVersion).back(background)
                    puts ("/#{" " * padding}").colorize(Colour::Default::White).back(background)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

            class SecurityMapDisplay

                include CatalogueDisplay

                module Default

                    Configuration = "Default configuration"
                    DirectoryHeading = "Directory descriptors"
                    FileHeading = "File descriptors"
                    UntypedHeading = "Descriptors without a specified type"
                    DirectoryType = "directory"
                    FileType = "file"
                    TypeTitle = "Type"
                    Owner = "Owner"
                    Group = "Group"
                    Mode = "Mode"
                    Capabilities = "Capabilities"
                    Access = "ACL"
                    Children = "Default child ACL"
                    Label = "SELinux"
                    None = "None"
                    Indent = "  "
                    TargetsIndent = "      "
                    Pattern = /[?*]+(?:\.[^\/\s*?]+)?/
                    CommonMode = "0755"
                    DirectoryWidth = 21
                    FileWidth = 29

                end

                def initialize(@map : ISM::Software::SecurityMap)
                end

                def show(software : ISM::Software::Information)
                    puts
                    title(software: software)
                    defaults(configuration: @map.defaultConfiguration)
                    section(type: Default::DirectoryType, heading: Default::DirectoryHeading)
                    section(type: Default::FileType, heading: Default::FileHeading)
                    section(type: nil, heading: Default::UntypedHeading)
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def heading(text : String)
                    puts
                    puts "  #{text.colorize(Colour::Default::Green)}"
                    puts
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Switch to one line per type when the default ownership table does not fit.
                private def defaults(configuration : ISM::Software::SecurityDefaultConfiguration)
                    heading(text: Default::Configuration)
                    ownerWidth = {configuration.fileUser.size, configuration.directoryUser.size, 9}.max + 4
                    groupWidth = {configuration.fileGroup.size, configuration.directoryGroup.size, 9}.max + 4
                    wide = columns >= 24 + ownerWidth + groupWidth

                    if wide
                        puts "#{Default::Indent}#{Default::TypeTitle.ljust(15)}#{Default::Owner.ljust(ownerWidth)}#{Default::Group.ljust(groupWidth)}#{Default::Mode}"
                    end

                    defaultRow(Default::FileType, configuration.fileUser, configuration.fileGroup, configuration.fileMode,
                               wide, ownerWidth, groupWidth)
                    defaultRow(Default::DirectoryType, configuration.directoryUser, configuration.directoryGroup, configuration.directoryMode,
                               wide, ownerWidth, groupWidth)
                    puts
                    attributes(configuration: configuration, indent: Default::Indent)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def defaultRow(type : String, user : String, group : String, mode : String,
                                       wide : Bool, ownerWidth : Int32, groupWidth : Int32)
                    if wide
                        print "#{Default::Indent}#{type.capitalize.ljust(15)}"
                        print printable(user).ljust(ownerWidth).colorize(Colour::Default::Purple)
                        print printable(group).ljust(groupWidth).colorize(Colour::Default::Blue)
                        puts colouredMode(mode: mode)
                    else
                        puts "#{Default::Indent}#{type.capitalize} #{permissions(user: user, group: group, mode: mode)}"
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Only group targets with identical ownership, mode, capabilities, ACLs and label.
                private def rule(entry : ISM::Software::SecurityDescriptor)
                    return {entry.user, entry.group, entry.mode, entry.capabilities, entry.acl.permissions,
                            entry.acl.defaultChildPermissions, entry.selinux.label}
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Exact paths take precedence. Keep wildcard runs in their original order.
                private def section(type : String?, heading : String)
                    entries = @map.descriptors.select { |entry| entry.type == type }

                    if entries.empty?
                        return
                    end

                    puts
                    puts "  #{heading.colorize(Colour::Default::Green)}"
                    exact, patterns = entries.partition { |entry| !@map.exactTarget(entry).nil? }
                    groups = exact.group_by { |entry| rule(entry: entry) }.values
                    patternGroups = wildcardGroups(entries: patterns)

                    if patternGroups.size == 1
                        groups.concat(patternGroups)
                    end

                    groups.sort_by! do |group|
                        first = group.first
                        {first.mode == Default::CommonMode ? 0 : 1, first.user == @map.defaultConfiguration.directoryUser ? 0 : 1, first.mode}
                    end

                    if patternGroups.size > 1
                        groups.concat(patternGroups)
                    end

                    groups.each do |group|
                        showGroup(entries: group)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Separate nonadjacent wildcard rules so that their priority stays visible.
                private def wildcardGroups(entries : Array(ISM::Software::SecurityDescriptor))
                    patternGroups = Array(Array(ISM::Software::SecurityDescriptor)).new

                    entries.each do |entry|
                        if patternGroups.empty? || rule(entry: patternGroups.last.first) != rule(entry: entry)
                            patternGroups << Array(ISM::Software::SecurityDescriptor).new
                        end

                        patternGroups.last << entry
                    end

                    return patternGroups
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def showGroup(entries : Array(ISM::Software::SecurityDescriptor))
                    first = entries.first
                    puts
                    puts "#{Default::Indent}#{permissions(user: first.user, group: first.group, mode: first.mode)}"
                    attributes(configuration: first, indent: Default::TargetsIndent)
                    paths = entries.map do |entry|
                        printable(@map.exactTarget(entry) || entry.target.to_s)
                    end

                    targets(paths: paths, directory: first.type == Default::DirectoryType)
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def permissions(user : String, group : String, mode : String) : String
                    owner = printable(user).colorize(Colour::Default::Purple)
                    identity = printable(group).colorize(Colour::Default::Blue)
                    return "#{colouredMode(mode: mode)}  #{owner}:#{identity}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # In 1777, highlight the sticky bit separately from the access bits.
                private def colouredMode(mode : String) : String
                    if mode.size == 4 && mode[0] != '0'
                        return "#{mode[0].colorize(Colour::Default::SoftRed)}#{mode[1..].colorize(Colour::Default::Amber)}"
                    end

                    return mode.colorize(Colour::Default::Amber).to_s
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Print all defaults once. Include differences even when a rule clears a default.
                private def attributes(configuration, indent : String)
                    baseline = @map.defaultConfiguration
                    all = configuration.is_a?(ISM::Software::SecurityDefaultConfiguration)
                    fields = Array(String).new

                    if all || configuration.capabilities != baseline.capabilities
                        fields << field(Default::Capabilities, configuration.capabilities)
                    end

                    if all || configuration.acl.permissions != baseline.acl.permissions
                        fields << field(Default::Access, configuration.acl.permissions.join(", "))
                    end

                    if !configuration.acl.defaultChildPermissions.empty? || configuration.acl.defaultChildPermissions != baseline.acl.defaultChildPermissions
                        fields << field(Default::Children, configuration.acl.defaultChildPermissions.join(", "))
                    end

                    if all || configuration.selinux.label != baseline.selinux.label
                        fields << field(Default::Label, configuration.selinux.label)
                    end

                    if !fields.empty?
                        separator = columns >= 72 ? "      " : "\n#{indent}"
                        puts "#{indent}#{fields.join(separator)}"
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def field(label : String, value : String?) : String
                    if !value || value.empty?
                        return "#{label}: #{Default::None.colorize(Colour::Default::DarkGray)}"
                    end

                    return "#{label}: #{printable(value).colorize(Colour::Default::Purple)}"
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                # Measure before colouring so escape sequences do not affect alignment.
                # Example: /etc/local.d/*.start keeps the entire suffix red.
                private def targets(paths : Array(String), directory : Bool)
                    minimum = directory ? Default::DirectoryWidth : Default::FileWidth
                    width = Math.max(minimum, paths.max_of { |path| Terminal.displayWidth(text: path) } + 2)
                    available = columns - Default::TargetsIndent.size
                    count = (available // width).clamp(1, directory ? 3 : 2)

                    paths.each_slice(count) do |row|
                        text = row.map_with_index { |path, index| index == row.size - 1 ? path : Terminal.padded(text: path, width: width) }.join
                        puts "#{Default::TargetsIndent}#{text.gsub(Default::Pattern) { |suffix| suffix.colorize(Colour::Default::SoftRed).to_s }}"
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end

        end

    end

end
