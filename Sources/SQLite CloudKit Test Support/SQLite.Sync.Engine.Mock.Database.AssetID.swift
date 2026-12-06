#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database {
            struct AssetID: Hashable {
                let recordID: CKRecord.ID
                let key: String
            }
        }
    #endif
#endif
