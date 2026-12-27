module ISM

    class Mirror

        include ISM::Core::Data::Exportable

        getter codeName : String
        getter urls : Array(String)
        getter mainUrl : Int32

        def initialize( @codeName = Default::CodeName,
                        @urls = Default::Urls,
                        @mainUrl = Default::MainUrl)
        end

        def self.filePath(codeName = Default::CodeName) : String
            return "#{Ism.hostSettings.targetPath}#{Path::MirrorsDirectory}#{codeName}.inf"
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

        def self.hostname(codeName : String, root : String)
            unless Default::FilePattern.matches?(codeName)
                raise ArgumentError.new(Default::Failed)
            end

            path = File.join(root, Path::MirrorsDirectory, "#{codeName}.inf")

            if codeName == Default::CodeName && !File.info?(path, follow_symlinks: false)
                return new.defaultUrl
            end

            readData(path).defaultUrl
        rescue failure
            ISM::Error.propagate(failure)
        end

        def self.sourcesLink(codeName : String) : String
            "#{hostname(codeName: codeName, root: Ism.hostSettings.targetPath)}#{Default::SourcesLinkDirectory}"
        rescue failure
            ISM::Error.propagate(failure)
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
