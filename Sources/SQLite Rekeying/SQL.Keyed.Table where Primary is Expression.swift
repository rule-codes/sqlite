#if SQL
    import IETF_RFC_9562
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite
    internal import SQLite_Rebuild
    import SQLite_SQL

    extension SQL.Keyed.Table where Self: Copyable, Definition.Primary: SQL.Columns.Expression, PrimaryKey: SQLite.Affinity.`Protocol` {
        static func rebuild(
            db: borrowing SQLite.Connection,
            uniqueness: SQLite.Rekeying.Uniqueness,
            function: String,
            migratedTableNames: [String],
            salt: String
        ) throws(SQLite.Rekeying.Error) -> SQLite.Rebuild {
            guard PrimaryKey.affinity.rawValue == SQLite.Affinity.text.rawValue else { throw .invalidPrimaryKey }
            let schema = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.`3`.Error) in
                try SQLite.Schema
                    .select(\.sql)
                    .where { $0.type.eq("table") && $0.table.eq(primary.name) }
                    .fetch.one(db)
                    .flatMap { $0 }
            }

            guard let schema
            else {
                throw .tableNotFound(primary.name)
            }

            let tableInfo = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.`3`.Error) in try SQLite.Pragma.Table.Info<Self>.all.fetch.all(db) }
            let primaryKeys = tableInfo.filter(\.isPrimaryKey)
            guard primaryKeys.isEmpty || primaryKeys.count == 1 && primaryKeys[0].isInt else { throw .invalidPrimaryKey }

            guard !primaryKeys.isEmpty || !tableInfo.contains(where: { $0.name.lowercased() == columns.primaryKey.name.lowercased() }) else {
                throw .invalidPrimaryKey
            }

            let foreignKeys = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.`3`.Error) in
                try SQLite.Pragma.Foreign.Key.List<Self>.all.fetch.all(db)
            }
            guard foreignKeys.allSatisfy({ migratedTableNames.contains($0.table) })
            else {
                throw .invalidForeignKey
            }

            let definition = try schema.rewritten(
                dropUniqueConstraints: uniqueness == .dropped,
                oldPrimaryKey: primaryKeys.first?.name,
                newPrimaryKey: columns.primaryKey.name,
                foreignKeys: foreignKeys.map(\.from),
                uuidFunction: function
            )

            var newColumns: [String] = []
            var convertedColumns: [ISO.`9075`.`2`.Fragment] = []
            if primaryKeys.first == nil {
                convertedColumns.append("NULL")
                newColumns.append(columns.primaryKey.name)
            }
            newColumns.append(contentsOf: tableInfo.map(\.name))
            convertedColumns.append(
                contentsOf: tableInfo.map { tableInfo -> ISO.`9075`.`2`.Fragment in
                    if tableInfo.name == columns.primaryKey.name, tableInfo.isInt {
                        $backfillUUID(id: #sql("\(quote: tableInfo.name)"), table: primary.name, salt: salt)
                            .fragment
                    } else if tableInfo.isInt,
                        let foreignKey = foreignKeys.first(where: { $0.from == tableInfo.name })
                    {
                        $backfillUUID(
                            id: #sql("\(quote: foreignKey.from)"),
                            table: foreignKey.table,
                            salt: salt
                        )
                        .fragment
                    } else {
                        ISO.`9075`.`2`.Fragment(quote: tableInfo.name)
                    }
                }
            )

            return SQLite.Rebuild(
                primary.name,
                as: ISO.`9075`.`2`.Fragment(definition),
                filling: zip(newColumns, convertedColumns).reduce(into: [:]) { filling, column in filling[column.0] = column.1 }
            )
        }
    }
#endif
