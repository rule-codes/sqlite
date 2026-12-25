#if SQL && CloudKit
    #if canImport(CloudKit)
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database {
            enum Asset {}
        }
    #endif
#endif
