module ISM

    class PackagedSoftware < ISM::Software

        def prepare
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def configure
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def build
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepareInstallation
            super

            makeDirectoryNoChroot(builtSoftwareDirectoryPathNoChroot)

            filesList = Dir.glob("#{mainWorkDirectoryPathNoChroot}/*", match: :dot_files)

            filesList.each do |entry|

                filename = "#{entry.gsub(mainWorkDirectoryPathNoChroot,"")}"

                moveFileNoChroot(entry,"#{builtSoftwareDirectoryPathNoChroot}#{filename}")

            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
