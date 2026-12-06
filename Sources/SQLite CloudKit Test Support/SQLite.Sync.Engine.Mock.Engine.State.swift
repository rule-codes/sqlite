#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import OrderedCollections
        package import Synchronization
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Engine {
            package final class State: CKSyncEngineStateProtocol {
                package let changeTag = Mutex(0)
                package let _pendingRecordZoneChanges = Mutex<
                    OrderedSet<CKSyncEngine.PendingRecordZoneChange>
                >([]
                )
                package let _pendingDatabaseChanges = Mutex<
                    OrderedSet<CKSyncEngine.PendingDatabaseChange>
                >([])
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
                _pendingRecordZoneChanges.withLock { Array($0) }
            }

            package var pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] {
                _pendingDatabaseChanges.withLock { Array($0) }
            }

            package func removeAll() {
                _pendingDatabaseChanges.withLock { $0.removeAll() }
                _pendingRecordZoneChanges.withLock { $0.removeAll() }
            }

            package func add(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) {
                self._pendingRecordZoneChanges.withLock {
                    $0.append(contentsOf: pendingRecordZoneChanges)
                }
            }

            package func remove(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) {
                self._pendingRecordZoneChanges.withLock {
                    $0.subtract(pendingRecordZoneChanges)
                }
            }

            package func add(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) {
                self._pendingDatabaseChanges.withLock {
                    $0.append(contentsOf: pendingDatabaseChanges)
                }
            }

            package func remove(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) {
                self._pendingDatabaseChanges.withLock {
                    $0.subtract(pendingDatabaseChanges)
                }
            }
        }
    #endif
#endif
