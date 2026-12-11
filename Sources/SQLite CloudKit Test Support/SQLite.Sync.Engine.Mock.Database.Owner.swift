#if CloudKit
    #if canImport(CloudKit)
        import CloudKit
        package import SQLite_CloudKit
        package import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database {
            struct Owner {
                weak var container: SQLite.Sync.Engine.Mock.Container?
            }
        }
    #endif
#endif
