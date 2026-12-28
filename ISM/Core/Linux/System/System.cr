module ISM::Core::Linux::System

    def self.architecture : String
        if LibC.linuxSystemName(info: out info).negative?
            raise IO::Error.from_errno(Default::ArchitectureFailure)
        end

        machine = info.machine
        name = String.new(chars: machine.to_unsafe)

        if name.empty?
            raise IO::Error.new(Default::ArchitectureFailure)
        end

        name
    rescue failure
        ISM::Error.propagate(failure)
    end
end
