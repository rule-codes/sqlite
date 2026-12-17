#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import ISO_9075
        import ISO_9075_Call_Level_Interface
        public import SQLite
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            // UNFROZEN: more failures of the sync engine can be added.
            public enum Error: Swift.Error {
                case accountUnavailable(CKAccountStatus)
                case assetDataNotFound(column: String)
                case binding(ISO.`9075`.Value.Failure)
                case cancelled
                case cloudKit(CKError)
                case database(SQLite.Error)
                case migration(SQLite.Sync.Migration.Error)
                case schema(SQLite.Sync.Engine.Schema.Error)
                case sharing(Sharing)
                case underlying(any Swift.Error)
                case unencodableColumns(recordName: String, [String: SQLite.Sync.Engine.Error])
                case unknownDeletionReason(CKDatabase.DatabaseChange.Deletion.Reason)
                case unrecognizedEvent(CKSyncEngine.Event)

                init<Thrown>(failure: ISO.`9075`.Failure<Thrown>) {
                    self =
                        switch failure {
                        case .database(let error): SQLite.Sync.Engine.Error(database: SQLite.Error(error))
                        case .body(let error): SQLite.Sync.Engine.Error(error)
                        }
                }

                init(database error: SQLite.Error) {
                    self = error.extendedCode == .interrupt ? .cancelled : .database(error)
                }

                package init(_ error: any Swift.Error) {
                    self =
                        switch error {
                        case let error as SQLite.Sync.Engine.Error: error
                        case let error as CKError: .cloudKit(error)
                        case let error as ISO.`9075`.Failure<any Swift.Error>: SQLite.Sync.Engine.Error(failure: error)
                        case let error as ISO.`9075`.Error: SQLite.Sync.Engine.Error(database: SQLite.Error(error))
                        case let error as SQLite.Error: SQLite.Sync.Engine.Error(database: error)
                        case let error as SQLite.Sync.Engine.Schema.Error: .schema(error)
                        case let error as SQLite.Sync.Migration.Error: .migration(error)
                        case let error as ISO.`9075`.Value.Failure: .binding(error)
                        case is CancellationError: .cancelled
                        default: .underlying(error)
                        }
                }
            }
        }

        extension SQLite.Sync.Engine.Error {
            package static func lift<T, Thrown>(
                _ body: () throws(Thrown) -> T
            ) throws(SQLite.Sync.Engine.Error) -> T {
                do throws(Thrown) {
                    return try body()
                } catch {
                    throw SQLite.Sync.Engine.Error(error)
                }
            }

            package static func result<T, Thrown>(
                _ body: () async throws(Thrown) -> T
            ) async -> Result<T, SQLite.Sync.Engine.Error> {
                do throws(SQLite.Sync.Engine.Error) {
                    return .success(try await lift(body))
                } catch {
                    return .failure(error)
                }
            }

            package static func lift<T, Thrown>(
                _ body: () async throws(Thrown) -> T
            ) async throws(SQLite.Sync.Engine.Error) -> T {
                do throws(Thrown) {
                    return try await body()
                } catch {
                    throw SQLite.Sync.Engine.Error(error)
                }
            }
        }
    #endif
#endif
