#if CloudKit
    #if canImport(CloudKit)
        import SQLite_CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.Mock.Database {
            /// The assets the mock database holds, keyed by record and field.
            enum Asset {}
        }
    #endif
#endif
