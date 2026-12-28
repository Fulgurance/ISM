module ISM::Component

  module Managed

    def self.files(role)
      Default::Supported["Component:#{role}"]?.try { |path| [path] } || [] of String
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.value?(role)
      Default::Roles.includes?(role)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.catalogue(folder, role, fields, registry = nil)
      case role
      when Storage::Default::Role
        names = fields["VALUES"]

        unless names.uniq == names && names.all? { |name| Storage::Default::FileSystems.has_key?(name) }
          raise ArgumentError.new("Invalid filesystem catalogue")
        end

        names
      when Managed::Default::ArchitectureRole
        unless fields["VALUES"]? == ["X86"]
          raise ArgumentError.new("Expected X86")
        end
        ["X86"]
      when Managed::Default::LanguageRole
        lines = PatchInformation.readRegular(path: File.join(folder, Managed::Default::LocaleCatalogue)).lines.reject(&.blank?)

        unless lines.shift? == "LOCALES"
          raise ArgumentError.new(Managed::Default::LocaleInvalid)
        end

        result = [Managed::Default::DefaultLocale]

        lines.each_slice(4) do |group|
          name = group.first.lchop("    name: ")

          unless group.size == 4 && group.first.starts_with?("    name: ") && name.matches?(Managed::Default::LocalePattern) &&
                 group[1].starts_with?("    language: ") && group[2].starts_with?("    territory: ") && group[3].starts_with?("    releases: ")
            raise ArgumentError.new("Invalid locale #{name}")
          end
          result << name
        end
        registry.try(&.localeNames(lines))
        result.uniq
      else
        lines = PatchInformation.readRegular(path: File.join(folder, Managed::Default::ZoneCatalogue)).lines.reject(&.blank?)

        unless lines.shift? == "TIMEZONES"
          raise ArgumentError.new(Managed::Default::TimezoneInvalid)
        end
        lines.map do |line|
          zone = line.strip

          unless zone.matches?(Managed::Default::ZonePattern)
            raise ArgumentError.new("Invalid timezone #{zone}")
          end
          zone
        end.uniq
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.state(root, key)
      File.join(root, Path::RuntimeDataDirectory, Managed::Default::Directory, key.split(':').last, Managed::Default::Record)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.atomic(path, content)
      dir = File.dirname(path)
      parent = dir

      until File.exists?(parent)
        if File.symlink?(parent)
          raise IO::Error.new("Unsafe component directory #{dir}")
        end

        parent = File.dirname(parent)
      end

      unless File.realpath(parent) == parent
        raise IO::Error.new("Unsafe component directory #{parent}")
      end
      Dir.mkdir_p(dir)
      unless File.realpath(dir) == dir
        raise IO::Error.new("Unsafe component directory #{dir}")
      end
      File.tempfile(Managed::Default::PlanPrefix, dir: dir) do |tmp|
        tmp.print(content)
        tmp.flush
        tmp.fsync
        tmp.close
        File.chmod(tmp.path, 0o644)
        File.rename(tmp.path, path)
      ensure
        tmp.close
        File.delete?(tmp.path)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.checkOwner(root, key, path)
      file = File.join(root, path)

      unless File.realpath(File.dirname(file)) == File.dirname(file)
        raise ArgumentError.new("Unsafe component directory for #{path}")
      end

      record = state(root, key)
      current = Software::Information::InstalledFile.capture(path, file)

      if File.exists?(record)
        previous = PatchInformation.readRegular(record).lines

        unless current && previous == [path, current.checksum]
          raise ArgumentError.new("Administrator changes detected in #{path}. Review the file before resolving #{key}.")
        end
      elsif current
        raise ArgumentError.new(Core::Interface.conflict(path, Core::Interface::Default::Unmanaged, key))
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def self.publish(root, key, value)
      path = Default::Supported[key]
      file = File.join(root, path)
      checkOwner(root, key, path)
      if key == Default::Timezone
        unless value.matches?(Managed::Default::ZonePattern)
          raise ArgumentError.new("Invalid timezone #{value}")
        end

        directory = File.join(root, Default::ZoneDirectory)
        target = File.join(directory, value)

        unless File.realpath(directory) == directory && File.realpath(target).starts_with?(directory + "/") && File.file?(target)
          raise ArgumentError.new("Invalid installed timezone #{value}")
        end
        File.open(target) { |io|
          unless io.read_string(4) == Managed::Default::TimezoneMagic
            raise ArgumentError.new("Invalid timezone data")
          end
        }

        link = File.join("..", Default::ZoneDirectory, value)

        if File.symlink?(file) && File.readlink(file) == link
          return
        end

        tmp = file + ".ism-" + Random::Secure.hex(12)
        File.symlink(link, tmp)
        begin
          File.rename(tmp, file)
        ensure
          File.delete?(tmp)
        end
        unless File.readlink(file) == link
          raise IO::Error.new(Managed::Default::ZoneVerify)
        end
      else
        unless Default::LocalePattern.matches?(value)
          raise ArgumentError.new(Default::LocaleInvalid)
        end

        content = "#{Default::LanguageVariable}=#{value}\n"

        if File.file?(file) && !File.symlink?(file) && File.read(file) == content
          return
        end
        atomic(file, content)
        unless File.read(file) == content
          raise IO::Error.new(Managed::Default::LocaleVerify)
        end
      end

      record = Software::Information::InstalledFile.capture(path, file).not_nil!
      atomic(state(root, key), "#{path}\n#{record.checksum.not_nil!}\n")
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
