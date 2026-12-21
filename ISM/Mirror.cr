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
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def self.generateConfiguration(path = filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self.new)

            rescue exception
                ISM::Error.report(exception)
        end

        def self.loadConfiguration(path = filePath)
            if !File.exists?(path)
                generateConfiguration(path)
            end

            return readData(path)

            rescue exception
                ISM::Error.report(exception)
        end

        def self.sourcesLink(codeName : String) : String
            begin
                return readData(filePath(codeName)).sourcesLink
            rescue
                return String.new
            end

            rescue exception
                ISM::Error.report(exception)
        end

        def writeConfiguration(path = self.class.filePath)
            Core::OperationGuard.publishConfiguration(path: path, configuration: self)

            rescue exception
                ISM::Error.report(exception)
        end

        def defaultUrl : String
            return @urls[@mainUrl]
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

        def sourcesLink : String
            return "#{defaultUrl}#{Default::SourcesLinkDirectory}"
        rescue ismFailure
            ISM::Error.propagate(ismFailure)
        end

    end

end
