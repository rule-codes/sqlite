#if SQL && CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            public protocol Delegate: AnyObject, Sendable {
                func account(
                    changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
                    in local: SQLite.Sync.Engine.Local
                ) async

                func quota(_ quota: SQLite.Sync.Engine.Quota, in scope: CKDatabase.Scope) async
            }
        }

        extension SQLite.Sync.Engine.Delegate {
            public func quota(_: SQLite.Sync.Engine.Quota, in _: CKDatabase.Scope) async {}

            public func account(
                changed changeType: CKSyncEngine.Event.AccountChange.ChangeType,
                in local: SQLite.Sync.Engine.Local
            ) async {
                switch changeType {
                case .signOut, .switchAccounts:
                    do throws(SQLite.Sync.Engine.Error) {
                        try await local.removeAll()
                    } catch {
                        local.engine.surface(error)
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
