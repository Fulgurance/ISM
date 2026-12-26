module ISM
    class Software
        class Information
            class InstalledFile

                include ISM::Core::Data::Exportable
                def_clone

                property kind = String.new
                property owner = String.new
                property group = String.new
                property mode = String.new

                getter path : String
                property checksum : String?
                property retiredSoname : String? = nil
                property installationPass : String? = nil
                property generatedConfiguration = false
                property adoptedConfiguration = false
                property distributedChecksum : String? = nil

                # Stores a path and its optional recorded checksum.
                # Example: directories have a path and no content checksum.
                def initialize(@path : String = String.new, @checksum : String? = nil)
                end

                # Records the installed entry without following symbolic links.
                # Example: a symlink records the SHA-512 of its link target text.
                def self.capture(path : String, installedPath : String) : InstalledFile?
                    information = File.info?(installedPath, follow_symlinks: false)

                    if !information
                        return nil
                    end

                    checksum = nil

                    if information.symlink?
                        linkTarget = File.readlink(installedPath)
                        checksum = "symlink-sha512:#{Digest::SHA512.hexdigest(linkTarget)}"
                    elsif information.file?
                        checksum = "sha512:#{regularFileChecksum(installedPath: installedPath)}"
                    end

                    entry = new(path: path, checksum: checksum)

                    entry.describe(info: information)
                    entry
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

                def describe(info : File::Info)
                    @kind = info.type.to_s
                    @owner = info.owner_id
                    @group = info.group_id
                    @mode = info.permissions.value.to_s(8)
                rescue failure
                    ISM::Error.propagate(failure)
                end

                # Streams the bytes of a regular file into SHA-512.
                # Example: if an entry becomes a symlink or special file, it is not read.
                private def self.regularFileChecksum(installedPath : String) : String
                    flags = LibC::O_RDONLY | LibC::O_NOFOLLOW | LibC::O_NONBLOCK | LibC::O_CLOEXEC
                    descriptor = LibC.open(installedPath, flags)

                    if descriptor < 0
                        raise File::Error.from_os_error(ISM::Software::Information::InstalledFile::Default::CannotOpenInstalledFileForChecksumText, Errno.value, file: installedPath)
                    end

                    input = IO::FileDescriptor.new(descriptor)

                    begin
                        if !input.info.file?
                            raise IO::Error.new((ISM::Software::Information::InstalledFile::Default::InstalledFileChangedTypeWhileRecordingItsChecksumText % {installedPath}))
                        end

                        digest = Digest::SHA512.new
                        digest.update(input)
                        return digest.hexfinal
                    ensure
                        input.close
                    end
                rescue ismFailure
                    ISM::Error.propagate(ismFailure)
                end

            end
        end
    end
end
