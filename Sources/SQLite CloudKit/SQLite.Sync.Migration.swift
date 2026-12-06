#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        public import SQLite
        import CryptoKit
        public import IETF_RFC_4122
        public import SQL
        import SQL_Macros
        public import SQLite_SQL

        extension SQLite.Sync {
            /// What a migration of tables to synchronizable primary keys keeps, and how it fails.
            public enum Migration {}
        }

        extension SQLite.Sync.Migration {
            /// Migrates `tables` from integer primary keys to UUIDs, made by `uuid`, in the caller's transaction.
            public static func run<each T: SQL.Keyed.Table>(
                _ db: borrowing SQLite.Connection,
                primaryKeys tables: repeat (each T).Type,
                uniqueness: Uniqueness = .kept,
                uuid: some SQLite.Function.Scalar<(), IETF.RFC.`4122`.UUID>
            ) throws(SQLite.Sync.Engine.Error)
            where
                repeat (each T).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T).TableColumns.PrimaryColumn: SQL.Columns.Expression
            {
                let salt = try SQLite.Sync.Engine.Error.lift {
                    try #sql("SELECT \(quote: uuid.name)()", as: IETF.RFC.`4122`.UUID.self).fetch.one(db)
                }
                try run(
                    db,
                    primaryKeys: repeat each tables,
                    uniqueness: uniqueness,
                    function: uuid.name,
                    salt: String(salt ?? IETF.RFC.`4122`.UUID.random())
                )
            }

            /// Migrates `tables` from integer primary keys to UUIDs, made by SQLite's `uuid()`, in the caller's
            /// transaction.
            public static func run<each T: SQL.Keyed.Table>(
                _ db: borrowing SQLite.Connection,
                primaryKeys tables: repeat (each T).Type,
                uniqueness: Uniqueness = .kept
            ) throws(SQLite.Sync.Engine.Error)
            where
                repeat (each T).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T).TableColumns.PrimaryColumn: SQL.Columns.Expression
            {
                try run(
                    db,
                    primaryKeys: repeat each tables,
                    uniqueness: uniqueness,
                    function: "uuid",
                    salt: String(IETF.RFC.`4122`.UUID.random())
                )
            }

            private static func run<each T: SQL.Keyed.Table>(
                _ db: borrowing SQLite.Connection,
                primaryKeys tables: repeat (each T).Type,
                uniqueness: Uniqueness,
                function: String,
                salt: String
            ) throws(SQLite.Sync.Engine.Error)
            where
                repeat (each T).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T).TableColumns.PrimaryColumn: SQL.Columns.Expression
            {
                db.add(function: $backfillUUID)
                defer { db.remove(function: $backfillUUID) }

                var migratedTableNames: [String] = []
                for table in repeat each tables {
                    migratedTableNames.append(table.tableName)
                }
                let indicesAndTriggersSQL = try SQLite.Sync.Engine.Error.lift {
                    try SQLiteSchema
                        .select(\.sql)
                        .where {
                            $0.tableName.in(migratedTableNames)
                                && $0.type.in([#bind(.index), #bind(.trigger)])
                                && $0.sql.isNot(nil)
                        }
                        .fetch.all(db)
                        .compactMap(\.self)
                }
                for table in repeat each tables {
                    try table.migrate(
                        db: db,
                        uniqueness: uniqueness,
                        function: function,
                        migratedTableNames: migratedTableNames,
                        salt: salt
                    )
                }
                for sql in indicesAndTriggersSQL {
                    try SQLite.Sync.Engine.Error.lift { try #sql(ISO.`9075`.Fragment(sql)).execute(db) }
                }

                let checks = try SQLite.Sync.Engine.Error.lift { try SQLite.Pragma.Foreign.Key.Check.all.fetch.all(db) }
                if !checks.isEmpty {
                    throw .migration(.foreignKeyViolations(checks))
                }
            }
        }

        @DatabaseFunction("swiftsqlite_icloud_backfillUUID")
        func backfillUUID(id: Int, table: String, salt: String) -> IETF.RFC.`4122`.UUID {
            let digest = Array(Insecure.MD5.hash(data: Array("\(table):\(id):\(salt)".utf8)))
            return IETF.RFC.`4122`.UUID(
                bytes: (
                    digest[0], digest[1], digest[2], digest[3], digest[4], digest[5], digest[6], digest[7],
                    digest[8], digest[9], digest[10], digest[11], digest[12], digest[13], digest[14], digest[15]
                )
            )
        }
    #endif

#endif
