import IETF_RFC_4122
import ISO_9075
import SQL
import SQL_Macros
import SQLite
import SQLite_SQL

extension SQL.Keyed.Table where Self: Copyable, Definition.Primary: SQL.Columns.Expression, PrimaryKey: SQLite.Affinity.`Protocol` {
    static func migrate(
        db: borrowing SQLite.Connection,
        uniqueness: SQLite.Rekeying.Uniqueness,
        function: String,
        migratedTableNames: [String],
        salt: String
    ) throws(SQLite.Rekeying.Error) {
        guard PrimaryKey.affinity.rawValue == SQLite.Affinity.text.rawValue else { throw .invalidPrimaryKey }
        let schema = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.Error) in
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

        let tableInfo = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.Error) in try SQLite.Pragma.Table.Info<Self>.all.fetch.all(db) }
        let primaryKeys = tableInfo.filter(\.isPrimaryKey)
        guard primaryKeys.isEmpty || primaryKeys.count == 1 && primaryKeys[0].isInt else { throw .invalidPrimaryKey }

        let foreignKeys = try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.Error) in
            try SQLite.Pragma.Foreign.Key.List<Self>.all.fetch.all(db)
        }
        guard foreignKeys.allSatisfy({ migratedTableNames.contains($0.table) })
        else {
            throw .invalidForeignKey
        }

        let newTableName = "new_\(primary.name)"
        let newSchema = try schema.rewriteSchema(
            dropUniqueConstraints: uniqueness == .dropped,
            oldPrimaryKey: primaryKeys.first?.name,
            newPrimaryKey: columns.primaryKey.name,
            foreignKeys: foreignKeys.map(\.from),
            uuidFunction: function
        )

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
                    ISO.`9075`.Fragment(quote: tableInfo.name)
                }
            }
        )

        try SQLite.Rekeying.Error.lift { () throws(ISO.`9075`.Error) in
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
