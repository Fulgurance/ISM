module ISM::Component
  module Bootloader
    def self.review(release)
      Core::Notification.kernelResolutionMessage(message: "Verify that the bootloader points to /boot/vmlinuz-#{release} before restarting. Existing entries were preserved.")
    rescue ismFailure
      ISM::Error.propagate(ismFailure)
    end
  end
end
