#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import Synchronization
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Engine {
            package final class State: CKSyncEngineStateProtocol {
                // swift-linter:disable:next lock without reason
                // REASON: SQLite triggers add pending changes synchronously on the writer's connection, and CKSyncEngineStateProtocol is synchronous; no await inside.
                package let pending = Mutex(Pending())
                private let fileID: StaticString
                private let filePath: StaticString
                private let line: UInt
                private let column: UInt

                package init(
                    fileID: StaticString = #fileID,
                    filePath: StaticString = #filePath,
                    line: UInt = #line,
                    column: UInt = #column
                ) {
                    self.fileID = fileID
                    self.filePath = filePath
                    self.line = line
                    self.column = column
                }
            }
        }

        extension SQLite.Sync.Engine.Mock.Engine.State {

            package var pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] {
                pending.withLock { $0.recordZoneChanges.elements }
            }

            package var pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] {
                pending.withLock { $0.databaseChanges.elements }
            }

            package func removeAll() {
                pending.withLock {
                    $0.databaseChanges.removeAll()
                    $0.recordZoneChanges.removeAll()
                }
            }

            package func add(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) {
                pending.withLock {
                    $0.recordZoneChanges.merge(pendingRecordZoneChanges)
                }
            }

            package func remove(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) {
                pending.withLock {
                    $0.recordZoneChanges.subtract(pendingRecordZoneChanges)
                }
            }

            package func add(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) {
                pending.withLock {
                    $0.databaseChanges.merge(pendingDatabaseChanges)
                }
            }

            package func remove(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) {
                pending.withLock {
                    $0.databaseChanges.subtract(pendingDatabaseChanges)
                }
            }
        }
    #endif
#endif
