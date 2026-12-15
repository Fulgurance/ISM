module ISM

    class FavouriteGroup

        module Default

            Name = "Default"

        end

        def_clone

        include ISM::Core::Data::Exportable

        getter name : String
        property softwares : Array(String)

        def initialize(@name = Default::Name, @softwares = Array(String).new)
        end

        def self.filePath(name = Default::Name) : String
            return "#{Ism.settings.rootPath}#{Path::FavouriteGroupsDirectory}#{name}.inf"
        end

        def self.generateConfiguration(path = filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

            rescue exception
                ISM::Error.show(className: "ISM::FavouriteGroup",
                                functionName: "generateConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.loadConfiguration(path = filePath)
            if !File.exists?(path)
                generateConfiguration(path)
            end

            return readData(path)

            rescue exception
                ISM::Error.show(className: "ISM::FavouriteGroup",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def writeConfiguration(path = self.class.filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self)

            rescue exception
                ISM::Error.show(className: "ISM::FavouriteGroup",
                                functionName: "writeConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

    end

end
