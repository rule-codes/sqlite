#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database.Asset {
            struct ID: Hashable {
                let recordID: CKRecord.ID
                let key: String
            }
        }
    #endif
#endif
