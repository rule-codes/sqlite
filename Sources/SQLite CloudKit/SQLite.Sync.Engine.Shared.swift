#if CloudKit
    #if canImport(CloudKit)
        import CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine {
            /// A share that a fetch brought, or the reference a record holds to one.
            enum Shared {
                case share(CKShare)
                case reference(CKShare.Reference)
            }
        }
    #endif
#endif
