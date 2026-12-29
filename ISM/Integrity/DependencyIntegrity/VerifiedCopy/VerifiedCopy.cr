module ISM::Integrity::DependencyIntegrity::VerifiedCopy

    def self.prepare(session, entries, &)
        directory = File.join(session.workspace, D::ImageView)

        Dir.mkdir(path: directory, mode: 0o755)
        yield directory, entries
        File.chmod(path: directory, permissions: 0o555)
        session.view = directory
        session.copyEntries = entries
        session.immutableCopy = Core::Linux::Immutable.supported?(directory: session.workspace)
    rescue failure
        ISM::Error.propagate(failure)
    end
end
