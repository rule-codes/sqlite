#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database {
            package struct Zone {
                package var zone: CKRecordZone
                package var records: [CKRecord.ID: CKRecord] = [:]
            }
        }
    #endif
#endif
