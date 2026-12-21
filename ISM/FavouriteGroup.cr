module ISM

    class FavouriteGroup

        module Default

            Name = "Default"
            InvalidFile = "Invalid plan request file %s."
            MissingRecord = "Cannot record a software request without a completed installation record for %s."
            PendingCleanup = "Finish or retry interrupted installations before cleaning software."
            AddReceipt = ".favourite"
            TransferReceipt = ".transfer"
            ReceiptPattern = /\A[0-9a-f]{64}\.(?:favourite|transfer)\z/

        end

        def_clone

        include ISM::Core::Data::Exportable

        getter name : String
        property softwares : Array(String)

        def initialize(@name = Default::Name, @softwares = Array(String).new)
        end

        def self.filePath : String
            return File.join(Ism.settings.rootPath, Path::RequestedFile)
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
