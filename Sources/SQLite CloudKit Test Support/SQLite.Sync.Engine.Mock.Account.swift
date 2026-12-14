#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import SQLite_CloudKit
        import SQLite_SQL
        package import Synchronization

        extension SQLite.Sync.Engine.Mock {
            package final class Account: Sendable {
                // swift-linter:disable:next lock without reason
                // REASON: tests set the status synchronously while the container and both database actors read it; no await inside.
                package let status: Mutex<CKAccountStatus>

                package init(status: CKAccountStatus = .available) {
                    self.status = Mutex(status)
                }
            }
        }
    #endif
#endif
