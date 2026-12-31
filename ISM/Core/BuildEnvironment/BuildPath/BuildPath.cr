module ISM
    module Core
        class BuildEnvironment
            # Resolve one entry in the same filesystem namespace as its build command.
            private class BuildPath

                @link = String.new
                @current = File::SEPARATOR_STRING
                @owner = LibC.geteuid.to_s
                @linkCount = 0
                @finalLink = false

                def initialize(@entry : Entry, @provider : Software::Information, @root : String, @chroot : Bool)
                end

                def verify
                    base = File.realpath(@root)
                    checkDirectory(base, File.info(base))
                    pending = @entry.path.split('/', remove_empty: true)
                    resolved = Array(String).new

                    until pending.empty?
                        part = pending.shift

                        if part == "."
                            next
                        end
                        if part == ".."
                            if resolved.empty?
                                reject(Default::OutsideRoot)
                            end
                            resolved.pop
                            next
                        end

                        @current = File.join([File::SEPARATOR_STRING] + resolved + [part])
                        file = File.join(base, @current)
                        info = File.info(file, follow_symlinks: false)

                        if info.symlink?
                            target = File.readlink(file)
                            @link = Default::LinkDetails % {@current.inspect, target.inspect}
                            checkOwner(info)
                            checkLink(target, pending.empty?)
                            if target.starts_with?('/')
                                unless @chroot || base == File::SEPARATOR_STRING
                                    reject(Default::AbsoluteLink)
                                end
                                resolved.clear
                            end
                            if target.ends_with?("/") && pending.empty?
                                pending << "."
                            end

                            pending = target.split('/', remove_empty: true) + pending
                        elsif pending.empty?
                            checkPermissions(info)
                            verifyDestination(file, info)
                            return
                        else
                            checkDirectory(file, info)
                            resolved << part
                        end
                    end

                    @current = File.join([File::SEPARATOR_STRING] + resolved)

                    if resolved.empty?
                        reject(Default::RootDirectory)
                    end

                    file = File.join(base, @current)
                    info = File.info(file, follow_symlinks: false)
                    checkDirectory(file, info)
                    verifyDestination(file, info)
                rescue exception : File::Error
                    reject(Default::MissingEntry % exception.message.to_s.inspect)
                end

                private def reject(reason : String) : NoReturn
                    raise Conflict.new(Default::VerificationFailure % {@entry.provider, @entry.name, @entry.path, @current.inspect, @link, reason})
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkOwner(info : File::Info)
                    unless info.owner_id == "0" || info.owner_id == @owner
                        reject(Default::InvalidOwner % {info.owner_id, @owner})
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkPermissions(info : File::Info)
                    checkOwner(info)
                    mode = info.permissions.value

                    unless (mode & 0o022).zero?
                        reject(Default::Writable % mode)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkDirectory(file : String, info : File::Info)
                    unless info.directory?
                        reject(Default::NotDirectory)
                    end
                    checkPermissions(info)
                    unless File::Info.executable?(file)
                        reject(Default::NoTraversal % info.permissions.value)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def checkLink(target : String, final : Bool)
                    @linkCount += 1

                    if @linkCount > Default::LinkLimit
                        reject(Default::TooManyLinks % Default::LinkLimit)
                    end
                    unless final
                        return
                    end

                    record = @provider.installedFiles.find { |item| item.path == @current }

                    unless @finalLink
                        record ||= @provider.installedFiles.find { |item| item.path == @entry.path }
                    end

                    @finalLink = true
                    checksum = record.try(&.checksum)

                    if checksum && checksum.starts_with?(Default::LinkChecksum)
                        unless checksum == "#{Default::LinkChecksum}#{Digest::SHA512.hexdigest(target)}"
                            reject(Default::ChangedLink)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def verifyDestination(file : String, info : File::Info)
                    if @entry.name == Software::BuildRequirements::Default::Program || Software::ProvidedEnvironmentVariable::Default::Executables.includes?(@entry.name)
                        unless info.file?
                            reject(Default::NotExecutable)
                        end
                        unless File::Info.executable?(file)
                            reject(Default::NoExecution % info.permissions.value)
                        end
                        verifyChecksum(file)
                    else
                        unless info.directory?
                            reject(Default::NotDirectory)
                        end
                        unless File::Info.executable?(file)
                            reject(Default::NoTraversal % info.permissions.value)
                        end

                        declared = "#{@entry.path}/"
                        resolved = "#{@current}/"

                        unless @provider.installedFiles.any? { |item| item.path.starts_with?(resolved) || (!@finalLink && item.path.starts_with?(declared)) }
                            reject(Default::MissingContents)
                        end
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                private def verifyChecksum(file : String)
                    record = @provider.installedFiles.find { |item| item.path == @entry.path }

                    if @finalLink || !record
                        record = @provider.installedFiles.find { |item| item.path == @current }
                    end
                    unless record
                        reject(Default::MissingRecord)
                    end
                    unless record.checksum
                        reject(Default::MissingChecksum)
                    end

                    captured = Software::Information::InstalledFile.capture(path: @entry.path, installedPath: file)

                    unless captured && captured.checksum == record.checksum
                        reject(Default::ChangedFile)
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
