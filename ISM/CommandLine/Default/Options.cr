module ISM
    class CommandLine
        module Default
            Options = ISM::Error.startup do
                [ ISM::Option::Version.new,
                  ISM::Option::Software.new,
                  ISM::Option::Plan.new,
                  ISM::Option::Storage.new,
                  ISM::Option::Environment.new,
                  ISM::Option::Component.new,
                  ISM::Option::Implementation.new,
                  ISM::Option::Kernel.new,
                  ISM::Option::Port.new,
                  ISM::Option::Security.new,
                  ISM::Option::Settings.new,
                  ISM::Option::Tools.new]
            end
        end
    end
end
