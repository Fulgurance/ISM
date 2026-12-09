module ISM

    class PatchInformation

        include ISM::Core::Data::Exportable

        getter id : String
        getter referenceUrl : String
        getter author : String
        getter title : String
        getter description : String

        def initialize( @id = String.new,
                        @referenceUrl = String.new,
                        @author = String.new,
                        @title = String.new,
                        @description = String.new)
        end

        def self.loadConfiguration(path = filePath)
            if !File.exists?(path)
                generateConfiguration(path)
            end

            return readData(path)

            rescue exception
                ISM::Error.show(className: "ISM::PatchInformation",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def writeConfiguration(path = self.class.filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self)

            rescue exception
                ISM::Error.show(className: "ISM::PatchInformation",
                                functionName: "writeConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

    end

end
