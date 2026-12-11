#if CloudKit
    #if canImport(CloudKit)
        import CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine {
            enum Shared {
                case share(CKShare)
                case reference(CKShare.Reference)
            }
        }
    #endif
#endif
