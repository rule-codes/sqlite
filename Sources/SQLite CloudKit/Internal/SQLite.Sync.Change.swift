#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQL
        import SQL_Macros
        package import SQLite_SQL

        extension SQLite.Sync {
            /// A change that waits to be sent, kept between launches.
            @Table("swiftsqlite_icloud_pendingRecordZoneChanges")
            package struct Change {
                @Column(as: SQLite.Sync.Change.Representation.self)
                // swift-linter:disable:next compound identifier
                // REASON: the name is a column of the stored sync metadata, which existing databases hold.
                package let pendingRecordZoneChange: CKSyncEngine.PendingRecordZoneChange
            }
        }

        extension SQLite.Sync.Change {
            package init(_ pendingRecordZoneChange: CKSyncEngine.PendingRecordZoneChange) {
                self.pendingRecordZoneChange = pendingRecordZoneChange
            }
        }
    #endif

#endif
