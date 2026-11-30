module ISM

    class Port

        include JSON::Serializable

        property name : String
        property url : String

        def initialize( @name = String.new,
                        @url = String.new)
        end

        def self.filePathPrefix : String
            return Ism.settings.rootPath+Path::PortsDirectory
        end

        def self.directoryPathPrefix : String
            return Ism.settings.rootPath+Path::SoftwaresDirectory
        end

        def self.exists(name : String) : Bool
            Dir.glob("#{self.filePathPrefix}/*").each do |port|
                filename = port.sub(self.filePathPrefix,"")[0..-6]

                if filename.downcase == name.downcase || "@#{filename.downcase}" == name.downcase
                    return true
                end
            end

            return false

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "exists",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.delete(name : String)
            Dir.glob("#{self.filePathPrefix}/*").each do |port|
                filename = port.sub(self.filePathPrefix,"")[0..-6]

                if filename.downcase == name.downcase || "@#{filename.downcase}" == name.downcase
                    File.delete(self.filePathPrefix+filename+".json")
                    FileUtils.rm_r(self.directoryPathPrefix+filename)
                    break
                end
            end

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "delete",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.filePath(name : String) : String
            return filePathPrefix+name+".json"
        end

        def self.directoryPath(name : String) : String
            return directoryPathPrefix+name
        end

        def self.loadConfiguration(path = filePath)
            return from_json(File.read(path))

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.softwareNumber(name : String) : Int32
            return Dir.glob("#{self.directoryPath(name)}/*").size

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "softwareNumber",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def filePath : String
            return self.class.filePathPrefix+@name+".json"
        end

        def directoryPath : String
            return self.class.directoryPathPrefix+@name
        end

        def softwareNumber
            return self.class.softwareNumber(@name)
        end

        def writeConfiguration
            file = File.open(filePath,"w")
            to_json(file)
            file.close

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "writeConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def isAvailable : Bool
            process = Process.new(  "git ls-remote",
                                    shell: true,
                                    chdir: directoryPath)
            result = process.wait

            return result.success?

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "isAvailable",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def setup
            Dir.mkdir_p(directoryPath)

            Process.run("git init",
                        shell: true,
                        chdir: directoryPath)

            Process.run("git remote add origin #{@url}",
                        shell: true,
                        chdir: directoryPath)
        end

        def open : Bool
            setup

            if isAvailable
                writeConfiguration
                return true
            else
                FileUtils.rm_r(directoryPath)
                return false
            end

            rescue exception
                ISM::Error.show(className: "ISM::Port",
                                functionName: "open",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        # Checks for a Git checkout with a commit, even if its working tree is empty.
        # Example: an opened port with only git init is not checked out yet.
        def checkedOut? : Bool
            if !File.exists?(File.join(directoryPath, ".git"))
                return false
            end

            result = Process.run(command: "git", args: ["rev-parse", "--verify", "HEAD^{commit}"],
                                 chdir: directoryPath, output: Process::Redirect::Close,
                                 error: Process::Redirect::Close)
            return result.success?
        end

        # Counts package names that have at least one version's information file.
        # Example: two versions of curl and a README count as one package.
        def availableSoftwareCount : Int32
            return Dir.children(directoryPath).count do |entry|
                hasSoftwareVersion?(softwarePath: File.join(directoryPath, entry))
            end
        end

        # Finds an ISM version entry without reading its metadata or installer.
        # Example: a package directory with only a README has no available versions.
        private def hasSoftwareVersion?(softwarePath : String) : Bool
            if !Dir.exists?(softwarePath) || File.basename(softwarePath).starts_with?(".git")
                return false
            end

            return Dir.children(softwarePath).any? do |version|
                File.file?(File.join(softwarePath, version, Filename::Information))
            end
        end

        # Fetches the registered port and updates its checkout only when the revision changes.
        # Example: a failed fetch leaves the last usable checkout in place.
        def synchronize : Bool
            path = directoryPath

            if !prepareSynchronizationCheckout(path: path)
                return false
            end

            previousRevision = synchronizationRevision(path: path, reference: "HEAD")
            fetched = runSynchronizationGit(path: path, arguments: ["fetch", "--depth", "1", "--no-tags", "--no-recurse-submodules", "--", @url, "refs/heads/master"])

            if !fetched
                return false
            end

            nextRevision = synchronizationRevision(path: path, reference: "FETCH_HEAD")

            if nextRevision.nil?
                return false
            end

            if previousRevision == nextRevision
                return true
            end

            return updateSynchronizationCheckout(path: path, revision: nextRevision)

            rescue exception : IO::Error | File::Error
                return false
        end

        # Initializes a new port directory and reuses a checkout already opened by ISM.
        # Example: a registered port with no .git directory starts with git init.
        private def prepareSynchronizationCheckout(path : String) : Bool
            Dir.mkdir_p(path)

            if File.exists?(File.join(path, ".git"))
                return true
            end

            return runSynchronizationGit(path: path, arguments: ["init"])
        end

        # Returns the commit resolved by a Git reference, or nil if it is missing.
        # Example: an initialized port with no checkout has no HEAD commit.
        private def synchronizationRevision(path : String, reference : String) : String?
            output = IO::Memory.new
            success = runSynchronizationGit(path: path, arguments: ["rev-parse", "--verify", "#{reference}^{commit}"], output: output)

            if !success
                return nil
            end

            return output.to_s.strip
        end

        # Checks out the fetched commit and protects local edits and untracked files.
        # Example: a locally edited installer leaves the old checkout intact and reports a failed sync.
        private def updateSynchronizationCheckout(path : String, revision : String) : Bool
            status = IO::Memory.new
            clean = runSynchronizationGit(path: path, arguments: ["status", "--porcelain", "--untracked-files=all"], output: status)

            if !clean || !status.to_s.empty?
                return false
            end

            return runSynchronizationGit(path: path, arguments: ["checkout", "--quiet", "--no-overwrite-ignore", "-B", "master", revision])
        end

        # Runs Git with separate arguments in the port directory.
        # Example: a remote URL containing spaces is passed as one argument.
        private def runSynchronizationGit(path : String, arguments : Array(String), output = Process::Redirect::Close) : Bool
            result = Process.run(command: "git", args: arguments, chdir: path, output: output, error: Process::Redirect::Close)
            return result.success?
        end

    end

end
