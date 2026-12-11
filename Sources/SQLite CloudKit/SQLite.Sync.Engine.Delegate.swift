#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public protocol Delegate: AnyObject, Sendable {
                func account(
                    changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
                    in syncEngine: SQLite.Sync.Engine
                ) async
            }
        }

        extension SQLite.Sync.Engine.Delegate {
            public func account(
                changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
                in syncEngine: SQLite.Sync.Engine
            ) async {
                switch changeType {
                case .signOut, .switchAccounts:
                    do throws(SQLite.Sync.Engine.Error) {
                        try await syncEngine.removeAll()
                    } catch {
                        syncEngine.surface(SQLite.Sync.Engine.Error(error))
                    }

                case .signIn:
                    break

                @unknown default:
                    break
                }
            }
        }
    #endif

#endif
