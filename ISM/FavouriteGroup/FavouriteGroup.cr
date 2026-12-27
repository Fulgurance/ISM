module ISM

    class FavouriteGroup

        def_clone

        include ISM::Core::Data::Exportable

        getter name : String
        property softwares : Array(String)

        def initialize(@name = Default::Name, @softwares = Array(String).new)
        end

        def self.filePath : String
            return File.join(Ism.hostSettings.targetPath, Path::RequestedFile)
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def writeConfiguration(path = self.class.filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self)

            rescue exception
                ISM::Error.report(exception)
        end

    end
end
