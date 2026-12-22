module ISM
    class PythonPackageSoftware < ISM::SemiVirtualSoftware

        include PackageInstallation

        def preparePythonPackage(version = String.new)
            requirement = ISM::PythonPackageSoftware::Default::PythonPackageRequirementFormat % {@information.name, @information.version}
            installPythonPackage(source: requirement, version: version)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def prepare
            super

            prefix = ISM::PythonPackageSoftware::Default::PythonOptionPrefix

            @information.options.each do |option|
                optionName = option.name

                if optionName.starts_with?(prefix) && option.active
                    preparePythonPackage(version: optionName[prefix.size..-1])
                end
            end
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end
end
