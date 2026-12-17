#if CloudKit
    #if canImport(CloudKit)
        package import SQLite
        package import CloudKit
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_stateSerialization")
        package struct StateSerialization {
            @Column(as: SQLite.Sync.Scope.self, primaryKey: true)
            package var scope: CKDatabase.Scope
            package var data: StateSerialization.Encoded
        }

        extension StateSerialization {
            package static func stored(
                _ scope: CKDatabase.Scope,
                in metadatabase: UserDatabase
            ) throws(SQLite.Sync.Engine.Error) -> CKSyncEngine.State.Serialization? {
                let encoded = try metadatabase.read { db in
                    try StateSerialization
                        .find(#bind(scope))
                        .select(\.data)
                        .fetch.one(db)
                }
                return try encoded?.serialization()
            }
        }
    #endif

#endif
