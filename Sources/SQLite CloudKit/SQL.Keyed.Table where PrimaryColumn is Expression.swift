#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        public import SQLite
        public import IETF_RFC_4122
        public import SQL
        import SQL_Macros

        extension SQL.Keyed.Table where Self: Copyable, TableColumns.PrimaryColumn: SQL.Columns.Expression {
            static func migrate(
                db: borrowing SQLite.Connection,
                uniqueness: SQLite.Sync.Migration.Uniqueness,
                function: String,
                migratedTableNames: [String],
                salt: String
            ) throws(SQLite.Sync.Engine.Error) {
                let schema = try SQLite.Sync.Engine.Error.lift {
                    try SQLiteSchema
                        .select(\.sql)
                        .where { $0.type.eq(#bind(.table)) && $0.tableName.eq(tableName) }
                        .fetch.one(db)
                        .flatMap { $0 }
                }

                guard let schema
                else {
                    throw .migration(.tableNotFound(tableName))
                }

                let tableInfo = try SQLite.Sync.Engine.Error.lift { try SQLite.Pragma.Table.Info<Self>.all.fetch.all(db) }
                let primaryKeys = tableInfo.filter(\.isPrimaryKey)
                guard
                    (primaryKeys.count == 1 && primaryKeys[0].isInt)
                        || primaryKeys.isEmpty
                else {
                    throw .migration(.invalidPrimaryKey)
                }
                guard primaryKeys.count <= 1
                else {
                    throw .migration(.invalidPrimaryKey)
                }

                let foreignKeys = try SQLite.Sync.Engine.Error.lift {
                    try SQLite.Pragma.Foreign.Key.List<Self>.all.fetch.all(db)
                }
                guard foreignKeys.allSatisfy({ migratedTableNames.contains($0.table) })
                else {
                    throw .migration(.invalidForeignKey)
                }

                let newTableName = "new_\(tableName)"
                let newSchema: String
                do throws(SQLite.Sync.Migration.Error) {
                    newSchema = try schema.rewriteSchema(
                        dropUniqueConstraints: uniqueness == .dropped,
                        oldPrimaryKey: primaryKeys.first?.name,
                        newPrimaryKey: columns.primaryKey.name,
                        foreignKeys: foreignKeys.map(\.from),
                        uuidFunction: function
                    )
                } catch {
                    throw .migration(error)
                }

                var newColumns: [String] = []
                var convertedColumns: [ISO.`9075`.Fragment] = []
                if primaryKeys.first == nil {
                    convertedColumns.append("NULL")
                    newColumns.append(columns.primaryKey.name)
                }
                newColumns.append(contentsOf: tableInfo.map(\.name))
                convertedColumns.append(
                    contentsOf: tableInfo.map { tableInfo -> ISO.`9075`.Fragment in
                        if tableInfo.name == primaryKey.name, tableInfo.isInt {
                            return $backfillUUID(id: #sql("\(quote: tableInfo.name)"), table: tableName, salt: salt)
                                .queryFragment
                        } else if tableInfo.isInt,
                            let foreignKey = foreignKeys.first(where: { $0.from == tableInfo.name })
                        {
                            return $backfillUUID(
                                id: #sql("\(quote: foreignKey.from)"),
                                table: foreignKey.table,
                                salt: salt
                            )
                            .queryFragment
                        } else {
                            return ISO.`9075`.Fragment(quote: tableInfo.name)
                        }
                    }
                )

                try SQLite.Sync.Engine.Error.lift {
                    try #sql(ISO.`9075`.Fragment(newSchema)).execute(db)
                    try #sql(
                        """
                        INSERT INTO \(quote: newTableName) \
                        ("rowid", \(newColumns.map { "\(quote: $0)" }.joined(separator: ", ")))
                        SELECT "rowid", \(convertedColumns.joined(separator: ", ")) \
                        FROM \(Self.self)
                        ORDER BY "rowid"
                        """
                    )
                    .execute(db)
                    try #sql(
                        """
                        DROP TABLE \(Self.self)
                        """
                    )
                    .execute(db)
                    try #sql(
                        """
                        ALTER TABLE \(quote: newTableName) RENAME TO \(Self.self)
                        """
                    )
                    .execute(db)
                }
            }
        }

    #endif

#endif
