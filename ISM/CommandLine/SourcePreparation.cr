class ISM::CommandLine

    alias SourceDefaults = Mirror::Default
    alias SourceRequest = Tuple(String, String, String)
    @sourceQueue = Hash(String, Set(SourceRequest)).new
    @sourceReceipts = Hash(String, Hash(String, String)).new
    @sourceKeys = Hash(String, String).new
    @sourceHost = String.new
    @sourcesReady = false

    def collectSources(plan)
        plan.each do |item|
            selected = Mirror.selection(software: item)

            if item.declarative? || (!item.languageClass && SourceDefaults::SourceFree.matches?(PatchInformation.readRegular(path: item.requireFilePath)))
                unless selected.empty?
                    raise ArgumentError.new(SourceDefaults::Invalid % item.fullVersionName)
                end

                next
            end

            @sourceProgress.titles[item.archiveName] = item.colouredFullVersionName
            key = item.sourcesPublicKeyLink
            @sourceKeys[item.fullVersionName] = key
            queue = @sourceQueue[key] ||= Set(SourceRequest).new

            @sourceOrder << {key, item.archiveName}
            queue << {SourceDefaults::Main, item.archiveName, "#{item.fullName}=#{item.version}"}

            selected.each_key do |name|
                candidates = @softwares.flat_map(&.versions).select { |entry| entry.archiveName == name }
                owner = SourceDefaults::Standalone

                if candidates.size > 1
                    raise ArgumentError.new(SourceDefaults::Invalid % name)
                end

                if source = candidates.first?
                    unless source.sourcesPublicKeyLink == key
                        raise ArgumentError.new(SourceDefaults::Invalid % name)
                    end

                    approveAddition(software: source, review: @securityAssessment)

                    owner = "#{source.fullName}=#{source.version}"
                end

                @sourceOrder << {key, name}
                queue << {SourceDefaults::Extra, name, owner}
            end
        end

        unless @sourceQueue.empty?
            root = @planningRoot ? "/" : @hostSettings.targetPath
            mirror = @hostSettings.defaultMirror(forTarget: false)
            @sourceHost = Mirror.hostname(codeName: mirror, root: root)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    # The downloader inherits operation locks before the installation runtime starts.
    private def withSourceSupervision(&)
        if @supervisingInstallation
            return yield
        end

        superviseInstallation(enabled: true)

        begin
            yield
        ensure
            begin
                Core::InstallationChildren.stop
            ensure
                superviseInstallation(enabled: false)
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    @sourceJobs = {} of String => Mirror::Job
    @sourceDone = {} of String => String
    @sourceFailure : Exception?
    @sourceInterruptions = {} of String => Mirror::Interrupted
    @sourceOrder = [] of Tuple(String, String)
    @sourceLock : File?
    @sourceMode = ""
    @sourceTransfer = Mirror::Transfer.new
    @sourceWake = Channel(Nil).new(1)
    @sourceRunning = 0
    @sourceFinished = Channel(Nil).new(1)

    private def readSources
        unless SourceDefaults::Host.matches?(@sourceHost)
            raise ArgumentError.new(SourceDefaults::Invalid % @sourceHost)
        end

        base = "https://#{@sourceHost}/"
        @sourceWindow.clear
        @sourceJobs.clear
        @sourceDone.clear
        @sourceInterruptions.clear
        @sourceTransfer = Mirror::Transfer.new
        @sourceFailure = nil
        @sourceProgress.ready = 0
        @sourceProgress.finished = nil
        @sourceLock = Core::Security.runAsSuperUser(propagate: true) do
            Mirror.directory(path: SourceDefaults::State)
            Mirror.directory(path: SourceDefaults::Cache)
            Mirror.lock(directory: SourceDefaults::Cache)
        end

        @sourceQueue.each do |key, queue|
            records = @sourceTransfer.catalogue(base: base, key: key, freshness: @hostSettings.catalogueFreshness)
            receipts = @sourceReceipts[key] = {} of String => String

            queue.each do |kind, name, owner|
                archive = records[kind][name]?
                previous = archive.try { |entry| @sourceJobs[entry.digest]? }

                unless archive && archive.owner == owner && (!previous || {previous.archive.size, previous.archive.limits} == {archive.size, archive.limits})
                    raise IO::Error.new(SourceDefaults::Invalid % name)
                end

                receipts[name] = archive.digest
                @sourceJobs[archive.digest] ||= Mirror::Job.new(url: "#{base}#{kind}/#{name}", name: name, authority: key, archive: archive)
            end
        end

        ordered = {} of String => Mirror::Job

        @sourceOrder.each do |key, name|
            digest = @sourceReceipts[key][name]
            ordered[digest] = @sourceJobs[digest]
        end

        @sourceJobs = ordered
        @sourceProgress.total = @sourceJobs.size
        @sourceMode = Core::Security.runAsSuperUser(propagate: true) do
            required = @sourceJobs.values.sum(0_i64) { |job| Mirror.required(job: job) }

            if Core::Linux::Filesystem.capacity(path: SourceDefaults::Cache).available < required
                raise IO::Error.new("Insufficient space for verified sources. Need #{required} bytes")
            end

            Mirror.protection(settings: @hostSettings)
        end

        if @sourceMode == Core::Security::Policy::Default::PlainSource
            puts SourceDefaults::Reduced.colorize(Core::Colour::Default::Amber)
        end
    rescue failure
        releaseSources
        ISM::Error.propagate(failure)
    end

    private def releaseSources
        @sourceLock.try(&.close)
        @sourceLock = nil
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def sourceLimit
        limit = @hostSettings.downloadParallelism

        if limit != SourceDefaults::Automatic
            return limit.to_i
        end

        capacity = Core::Parallelism.sample

        if capacity
            return Math.min(capacity[1], capacity[3] // SourceDefaults::MemoryPerTransfer).clamp(1, SourceDefaults::Parallel).to_i
        end

        1
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def prepareArchive(job)
        started = Time.instant
        initial = 0_i64
        method = @sourceTransfer.prepare(job: job, method: @sourceMode) do |stage, bytes|
            if stage == "Resuming"
                initial = bytes
            end

            @sourceProgress.update(job: job, stage: stage, bytes: bytes, started: started, initial: initial)
        end

        @sourceDone[job.archive.digest] = method
        @sourceProgress.ready += 1

        @sourceProgress.update(job: job, stage: "Verified", bytes: job.archive.size, started: started, initial: initial, method: method)
        ISM::Log.event(kind: Core::Security::Policy::Default::Source, status: method, detail: job.name)
    rescue failure
        ISM::Error.propagate(failure)
    end

    @sourceConsumer : Process?
    @sourceWindow = Set(String).new

    # Include every addition required by a package, even when it exceeds the transfer limit.
    private def advanceSources(plan, index)
        remaining = SourceDefaults::LookAhead

        while index < plan.size && remaining > 0
            digests = sourceEvidence(software: plan[index]).values

            unless digests.empty?
                @sourceWindow.concat(digests)
                remaining -= 1
            end

            index += 1
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def launchSources
        pending = Deque(Mirror::Job).new(@sourceJobs.values)
        count = Math.min(@hostSettings.downloadParallelism.to_i? || SourceDefaults::Parallel, pending.size)
        @sourceFinished = Channel(Nil).new(1)
        @sourceRunning = count

        count.times do |slot|
            spawn do
                begin
                    until pending.empty? || @sourceTransfer.cancelled
                        if (@sourceProgress.background && !@sourceWindow.includes?(pending.first.archive.digest)) || slot >= sourceLimit
                            sleep 250.milliseconds
                            next
                        end

                        if job = pending.shift?
                            begin
                                prepareArchive(job: job)
                            rescue failure : Mirror::Interrupted
                                @sourceInterruptions[job.archive.digest] = failure
                            end

                            select
                            when @sourceWake.send(nil)
                            else
                            end

                            Fiber.yield
                        end
                    end
                rescue failure
                    unless @sourceTransfer.cancelled
                        @sourceFailure ||= failure

                        process = @sourceConsumer

                        if process && !process.terminated?
                            Core::Security.runAsSuperUser(propagate: true) { process.signal(Signal::KILL) }
                        end

                        @sourceTransfer.stop
                    end
                ensure
                    @sourceRunning -= 1

                    if @sourceRunning.zero?
                        @sourceFinished.send(nil)
                    end

                    select
                    when @sourceWake.send(nil)
                    else
                    end
                end
            end
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def waitSources(required = @sourceJobs.keys)
        while @sourceRunning > 0 && !@sourceFailure && !required.all? { |digest| @sourceDone.has_key?(digest) } &&
              required.none? { |digest| @sourceInterruptions.has_key?(digest) }
            @sourceWake.receive
        end

        if failure = @sourceFailure
            raise failure
        end

        required.each do |digest|
            if failure = @sourceInterruptions[digest]?
                raise Mirror::Interrupted.new("#{@sourceJobs[digest].name} — #{failure.message}", cause: failure)
            end
        end

        unless required.all? { |digest| @sourceDone.has_key?(digest) }
            raise IO::Error.new(SourceDefaults::Failed)
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def finishSources
        unless @sourceJobs.empty?
            @sourceFinished.receive
        end

        releaseSources

        if failure = @sourceFailure
            raise failure
        end
    rescue failure
        ISM::Error.propagate(failure)
    end

    def prepareSources(background = false)
        if @sourcesReady || @sourceQueue.empty?
            return
        end

        Core::Notification.runningProcess(SourceDefaults::Preparing)

        withSourceSupervision do
            readSources

            @sourceProgress.background = background && @hostSettings.sourcePreparation == SourceDefaults::Automatic

            unless @sourceProgress.background
                launchSources
                finishSources
                waitSources
                @sourcesReady = true
            end
        end
    rescue failure
        releaseSources
        ISM::Error.propagate(failure)
    end

    private def extractionEvidence(software)
        result = {} of String => String

        sourceEvidence(software: software).each do |name, digest|
            if limits = @sourceJobs[digest].archive.limits
                result[name] = limits.join(",")
            end
        end

        result
    rescue failure
        ISM::Error.propagate(failure)
    end

    private def sourceEvidence(software)
        evidence = Hash(String, String).new
        key = @sourceKeys[software.fullVersionName]?

        if key
            receipts = @sourceReceipts[key]

            ([software.archiveName] + Mirror.selection(software: software).keys).each do |name|
                evidence[name] = receipts[name]
            end
        end

        evidence
    rescue failure
        ISM::Error.propagate(failure)
    end
end
