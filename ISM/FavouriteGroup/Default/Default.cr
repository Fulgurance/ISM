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
    end
end
