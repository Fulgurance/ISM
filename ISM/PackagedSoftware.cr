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

            makeDirectoryNoChroot(stagingPathNoChroot)

            filesList = Dir.glob("#{sourcePathNoChroot}/*", match: :dot_files)

            filesList.each do |entry|

                filename = "#{entry.gsub(sourcePathNoChroot,"")}"

                moveFileNoChroot(entry,"#{stagingPathNoChroot}#{filename}")

            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
