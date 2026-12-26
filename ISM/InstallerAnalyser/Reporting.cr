class ISM::InstallerAnalyser

  def self.report(error : Rejected)
    Core::Notification.clearCalculationProgress(title: String.new)
    log = ISM::Error.diagnosticLog([error.software, error.source, error.operation, error.message, error.cause.try(&.message), error.backtrace?.try(&.join("\n"))].compact.join("\n"))
    puts "\n#{Core::Notification.errorHeading(Default::Failure, installation: true)}\n\n"
    Core::Interface.field(Default::Software, Core::Display.safe(error.software))
    Core::Interface.field(Default::Source, Core::Display.safe(error.source), Core::Colour::Default::Purple)
    Core::Interface.field(Default::Operation, Core::Display.safe(error.operation), Core::Colour::Default::SoftRed)
    Core::Interface.field(Default::Rule, error.message.to_s)
    Core::Interface.field(Core::Interface::Default::Action, error.advice, Core::Colour::Default::Green)

    if log
      Core::Interface.field(Core::Interface::Default::Log, log)
    end
    puts "\n    #{Default::Stopped.colorize(Core::Colour::Default::Amber)}\n\n"
  rescue ismFailure
    ISM::Error.propagate(ismFailure)
  end
end
