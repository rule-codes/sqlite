#if CloudKit
    #if canImport(CloudKit)
        import SQLite
        extension SQLite.Sync.Engine.Error {
            struct Memory: Swift.Error {}
        }
    #endif
#endif
