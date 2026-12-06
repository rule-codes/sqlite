#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import ISO_9075_Foundation
        import ISO_9075_Call_Level_Interface
        public import SQLite
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public enum Error: Swift.Error {
                case accountUnavailable(CKAccountStatus)
                case assetDataNotFound(column: String)
                case binding(ISO.`9075`.Value.Failure)
                case cancelled
                case cloudKit(CKError)
                case database(SQLite.Error)
                case schema(SQLite.Sync.Engine.Schema.Error)
                case underlying(NSError)
                case unencodableColumns(recordName: String, [String: SQLite.Sync.Engine.Error])
                case unknownDeletionReason(CKDatabase.DatabaseChange.Deletion.Reason)
                case unrecognizedEvent(CKSyncEngine.Event)

                init(_ error: any Swift.Error) {
                    self =
                        switch error {
                        case let error as SQLite.Sync.Engine.Error: error
                        case let error as CKError: .cloudKit(error)
                        case let error as ISO.`9075`.Error: .database(SQLite.Error(error))
                        case let error as SQLite.Error: .database(error)
                        case let error as SQLite.Sync.Engine.Schema.Error: .schema(error)
                        case let error as ISO.`9075`.Value.Failure: .binding(error)
                        case is CancellationError: .cancelled
                        default: .underlying(error as NSError)
                        }
                }
            }
        }
    #endif
#endif
