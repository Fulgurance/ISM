module ISM
    class PythonPackageSoftware < ISM::SemiVirtualSoftware
        class Source < ISM::Software

            include ISM::PythonPackageSoftware::PackageInstallation

            def prepareInstallation
                super

                prefix = ISM::PythonPackageSoftware::Default::PythonOptionPrefix

                if !@information.optionGroups.any? { |group| group.options.any? { |name| name.starts_with?(prefix) } }
                    raise ArgumentError.new(ISM::PythonPackageSoftware::Default::MissingPythonGroup)
                end

                # For example, install Pycpio into both selected Python prefixes.
                @information.options.each do |option|
                    if option.active && option.name.starts_with?(prefix)
                        installPythonPackage(source: sourcePath, version: option.name.lchop(prefix))
                    end
                end
            rescue ismFailure
                ISM::Error.propagate(ismFailure)
            end

        end
    end
end
