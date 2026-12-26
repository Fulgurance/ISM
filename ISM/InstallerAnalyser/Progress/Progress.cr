class ISM::InstallerAnalyser
  class Progress
    @count = 0
    @last = Time.instant

    def initialize(@total : Int32, @visible : Bool = true)
    end

    # Use the same lines for policy, checkpoint hashes and the generated class.
    def snapshot(software, path, generated = nil)
      @count += 1
      now = Time.instant

      if @visible && (@count == 1 || now - @last >= Default::Delay)
        Core::Notification.calculationProgress(Default::Prefix, "#{Default::Pending}   #{@count} / #{@total}", @count)
        @last = now
      end

      lines = generated || PatchInformation.readRegular(path: path).lines
      tree = InstallerAnalyser.analyse(software, File.basename(path), lines, generated: !generated.nil?)
      {lines, tree}
    rescue error : Rejected
      ISM::Error.propagate(error)
    rescue error
      raise Rejected.new(software, path, error.message.to_s, Default::InvalidFile)
    end

    def finish
      unless @visible
        return
      end

      Core::Notification.clearCalculationProgress(title: String.new)

      title = Default::Result

      if @total != 1
        title = Default::Results
      end
      Core::Interface.title(Default::Heading)
      puts
      Default::Checks.each { |check| Core::Interface.field(check, Default::Accepted, Core::Colour::Default::Green, 22) }
      puts
      Core::Interface.field(title, @count, Core::Colour::Default::Green, 22)
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
