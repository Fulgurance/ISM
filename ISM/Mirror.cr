module ISM

    class Mirror

        module Default

            CodeName = "Uk"
            Urls = ["ism-mirror.co.uk"]
            MainUrl = 0
            SourcesLinkDirectory = "/sources/"

        end

        include ISM::Core::Data::Exportable

        getter codeName : String
        getter urls : Array(String)
        getter mainUrl : Int32

        def initialize( @codeName = Default::CodeName,
                        @urls = Default::Urls,
                        @mainUrl = Default::MainUrl)
        end

        def self.filePath(codeName = Default::CodeName) : String
            return "#{Ism.settings.rootPath}#{Path::MirrorsDirectory}#{codeName}.inf"
        end

        def self.generateConfiguration(path = filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

            rescue exception
                ISM::Error.show(className: "ISM::Mirror",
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
                ISM::Error.show(className: "ISM::Mirror",
                                functionName: "loadConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def self.sourcesLink(codeName : String) : String
            begin
                return readData(filePath(codeName)).sourcesLink
            rescue
                return String.new
            end

            rescue exception
                ISM::Error.show(className: "ISM::Mirror",
                                functionName: "sourcesLink",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def writeConfiguration(path = self.class.filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self)

            rescue exception
                ISM::Error.show(className: "ISM::Mirror",
                                functionName: "writeConfiguration",
                                errorTitle: "Execution failure",
                                error: "Failed to execute the function",
                                exception: exception)
        end

        def defaultUrl : String
            return @urls[@mainUrl]
        end

        def sourcesLink : String
            return "#{defaultUrl}#{Default::SourcesLinkDirectory}"
        end

    end

end
