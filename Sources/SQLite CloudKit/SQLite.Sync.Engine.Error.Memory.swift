#if CloudKit
    #if canImport(CloudKit)
        import SQLite
        extension SQLite.Sync.Engine.Error {
            /// A live sync engine was given a user database in memory.
            struct Memory: Swift.Error {}
        }
    #endif
#endif
