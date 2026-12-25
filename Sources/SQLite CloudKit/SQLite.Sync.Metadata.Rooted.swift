#if SQL && CloudKit
    #if canImport(CloudKit)
        import SQLite
        import SQLite_SQL
        import CloudKit
        import SQL_Macros
        import SQL

        extension SQLite.Sync.Metadata {
            @Selection
            struct Rooted {
                let parentRecordName: String?
                let recordName: String
                @Column(as: SQLite.Sync.Archive.System<CKRecord>?.self)
                let lastKnownServerRecord: CKRecord?
                let rootRecordName: String
                @Column(as: SQLite.Sync.Archive.System<CKRecord>?.self)
                let rootLastKnownServerRecord: CKRecord?
            }
        }
    #endif
#endif
