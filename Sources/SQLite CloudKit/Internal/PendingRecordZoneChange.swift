#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        public import SQL
        import SQL_Macros

        @Table("swiftsqlite_icloud_pendingRecordZoneChanges")
        package struct PendingRecordZoneChange {
            @Column(as: PendingRecordZoneChange.Representation.self)
            package let pendingRecordZoneChange: CKSyncEngine.PendingRecordZoneChange
        }

        extension PendingRecordZoneChange {
            package init(_ pendingRecordZoneChange: CKSyncEngine.PendingRecordZoneChange) {
                self.pendingRecordZoneChange = pendingRecordZoneChange
            }
        }
    #endif

#endif
