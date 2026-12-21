#if CloudKit
    #if canImport(CloudKit)
        import SQLite
        import SQLite_SQL
        extension SQLite.Sync.Engine.Error {
            struct Memory: Swift.Error {}
        }
    #endif
#endif
