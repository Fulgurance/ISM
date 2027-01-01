struct Crystal::System::Process

    # Use the runtime's fork lock and signal reset. Only syscall operations
    # belong between fork and exec. Never launch outside a requested group.
    def self.spawnOperation(argv, env, clear_env, input, output, error, chdir, group, detached)
        envp = Env.make_envp(env, clear_env)
        member = "0".to_unsafe
        pid = fork_for_exec

        if pid
            return pid
        end

        begin
            if detached && LibC.newOperationSession < 0
                LibC._exit(ISM::Core::Operation::Default::SetupFailure)
            end

            if group >= 0
                if LibC.write(group, member, 1) != 1
                    LibC._exit(ISM::Core::Operation::Default::SetupFailure)
                end

                LibC.close(group)
            end

            try_replace(argv, envp, input, output, error, chdir)
        ensure
            LibC._exit(ISM::Core::Operation::Default::ExecFailure)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end
end
