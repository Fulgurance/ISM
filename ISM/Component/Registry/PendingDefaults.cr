module ISM::Component

  class Registry

    # Each entry records the original request and any choices already enabled by it.
    private alias Requests = Hash(String, Tuple(Array(String), Array(String)))

    private def pendingPath
      File.join(Ism.hostSettings.targetPath, Path::SettingsComponentsDirectory, Default::PendingFile)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def pendingDefaults
      requests = Requests.new
      file = pendingPath

      unless File.info?(file, follow_symlinks: false)
        return requests
      end

      unless File.realpath(file) == file
        raise ArgumentError.new(Default::PendingInvalid)
      end

      PatchInformation.readRegular(path: file).each_line do |line|
        key, _, payload = line.partition('=')
        requested, separator, applied = payload.partition('|')
        values = requested.split(',')
        selected = applied.split(',', remove_empty: true)

        unless Default::KeyPattern.matches?(key) && !requests.has_key?(key) && !separator.empty? &&
               values.all? { |value| Default::InitialPattern.matches?(value) } &&
               values.uniq(&.downcase) == values && selected.uniq == selected && selected.all? { |id| values.any? { |value| value.downcase == id.downcase } }
          raise ArgumentError.new(Default::PendingInvalid)
        end

        requests[key] = {values, selected}
      end

      requests
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def persistDefaults(requests, original)
      if requests == original
        return
      end

      if requests.empty?
        File.delete?(pendingPath)
        return
      end

      content = String.build do |io|
        requests.each do |key, (values, selected)|
          io << key << '=' << values.join(',') << '|' << selected.join(',') << '\n'
        end
      end

      Managed.atomic(path: pendingPath, content: content)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    def awaitingDefaults(port : String?)
      pendingDefaults.any? do |_, (values, selected)|
        !port || (values - selected).any? { |value| !value.starts_with?('@') || value.starts_with?("@#{port}:") }
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end

    private def cancelDefaults(key, requests)
      if requests.has_key?(key)
        remaining = requests.dup
        remaining.delete(key)
        persistDefaults(requests: remaining, original: requests)
      end
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
