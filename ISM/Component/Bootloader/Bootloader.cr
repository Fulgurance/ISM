module ISM::Component
  module Bootloader
    def self.review(release)
      Core::Notification.kernelResolutionMessage(message: "Verify that the bootloader points to /boot/vmlinuz-#{release} before restarting. Existing entries were preserved.")
    end
  end
end
