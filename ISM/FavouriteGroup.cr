module ISM

    class FavouriteGroup

        module Default

            Name = "Default"
            ValidName = /\A[A-Za-z0-9][A-Za-z0-9_.-]{0,63}\z/
            InvalidName = "Use 1 to 64 letters, digits, dots, underscores or hyphens. Start with a letter or digit."
            InvalidFile = "Invalid favourite group file %s."
            MissingGroup = "Favourite group %s does not exist."
            MissingRecord = "Cannot register a favourite without a completed installation record for %s."
            PendingCleanup = "Finish or retry interrupted installations before cleaning software."
            Empty = "No favourites."
            Added = "Added %s to %s."
            AlreadyAdded = "%s is already in %s."
            Removed = "Removed %s from %s."
            NotMember = "%s is not in %s."
            AllGroups = "all favourite groups"
            Unavailable = "%s (missing or incomplete)"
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

        def self.filePath(name = Default::Name) : String
            raise ArgumentError.new(Default::InvalidName) unless Default::ValidName.matches?(name)
            return "#{Ism.settings.rootPath}#{Path::FavouriteGroupsDirectory}#{name}.inf"
        end

        def writeConfiguration(path = self.class.filePath(name))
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
