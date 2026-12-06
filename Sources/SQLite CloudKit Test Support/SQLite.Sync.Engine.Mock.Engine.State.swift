#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_CloudKit
        package import Synchronization
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Engine {
            package final class State: CKSyncEngineStateProtocol {
                package let changeTag = Mutex(0)
                package let _pendingRecordZoneChanges = Mutex<[CKSyncEngine.PendingRecordZoneChange]>([])
                package let _pendingDatabaseChanges = Mutex<[CKSyncEngine.PendingDatabaseChange]>([])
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
                _pendingRecordZoneChanges.withLock { $0 }
            }

            package var pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] {
                _pendingDatabaseChanges.withLock { $0 }
            }

            package func removeAll() {
                _pendingDatabaseChanges.withLock { $0.removeAll() }
                _pendingRecordZoneChanges.withLock { $0.removeAll() }
            }

            package func add(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) {
                self._pendingRecordZoneChanges.withLock {
                    $0.merge(pendingRecordZoneChanges)
                }
            }

            package func remove(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) {
                self._pendingRecordZoneChanges.withLock {
                    $0.subtract(pendingRecordZoneChanges)
                }
            }

            package func add(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) {
                self._pendingDatabaseChanges.withLock {
                    $0.merge(pendingDatabaseChanges)
                }
            }

            package func remove(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) {
                self._pendingDatabaseChanges.withLock {
                    $0.subtract(pendingDatabaseChanges)
                }
            }
        }

        extension Array where Element: Hashable {
            /// Appends each of `elements` that the array does not hold yet, in order.
            fileprivate mutating func merge(_ elements: [Element]) {
                var members = Set(self)
                for element in elements where members.insert(element).inserted {
                    append(element)
                }
            }

            /// Removes every element that `elements` holds.
            fileprivate mutating func subtract(_ elements: [Element]) {
                let removed = Set(elements)
                removeAll { removed.contains($0) }
            }
        }
    #endif
#endif
