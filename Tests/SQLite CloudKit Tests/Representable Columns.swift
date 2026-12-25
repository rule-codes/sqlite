#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support

    @Table
    struct Representable {
        @Column(as: SQLite.Sync.Archive.System<CKShare>.self)
        var share: CKShare
        @Column(as: SQLite.Sync.Archive.System<CKShare>?.self)
        var optionalShare: CKShare?
        @Column(as: SQLite.Sync.Archive.System<CKRecord>.self)
        var record: CKRecord
        @Column(as: SQLite.Sync.Archive.System<CKRecord>?.self)
        var optionalRecord: CKRecord?
    }

    @DatabaseFunction(
        as: ((
            SQLite.Sync.Archive.System<CKShare>,
            SQLite.Sync.Archive.System<CKRecord>,
            SQLite.Sync.Archive.System<CKShare>?,
            SQLite.Sync.Archive.System<CKRecord>?
        ) -> Void).self
    )
    nonisolated func representableArguments(
        share: CKShare,
        record: CKRecord,
        optionalShare: CKShare?,
        optionalRecord: CKRecord?
    ) {
    }
#endif
