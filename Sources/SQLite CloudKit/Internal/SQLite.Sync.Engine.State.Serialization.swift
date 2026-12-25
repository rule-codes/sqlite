#if SQL && CloudKit
    #if canImport(CloudKit)
        import SQLite
        package import SQLite_SQL
        package import CloudKit
        package import SQL
        import SQL_Macros

        extension SQLite.Sync.Engine.State {
            @Table("rulecodes_icloud_stateSerialization")
            package struct Serialization {
                @Column(as: SQLite.Sync.Scope.self, primaryKey: true)
                package var scope: CKDatabase.Scope
                package var data: Encoded
            }
        }

        extension SQLite.Sync.Engine.State.Serialization {
            package static func stored(
                _ scope: CKDatabase.Scope,
                in metadatabase: UserDatabase
            ) throws(SQLite.Sync.Engine.Error) -> CKSyncEngine.State.Serialization? {
                let encoded = try metadatabase.read { db in
                    try Self
                        .find(#bind(scope))
                        .select(\.data)
                        .fetch.one(db)
                }
                return try encoded?.serialization()
            }
        }
    #endif

#endif
