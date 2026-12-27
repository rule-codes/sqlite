#if SQL
    package import SQLite_SQL

    extension String {
        package func rewritten(
            dropUniqueConstraints: Bool,
            oldPrimaryKey: String?,
            newPrimaryKey: String,
            foreignKeys: [String],
            uuidFunction: String
        ) throws(SQLite.Rekeying.Error) -> String {
            var substring = self[...].utf8
            return try substring.rewriteSchema(
                dropUniqueConstraints: dropUniqueConstraints,
                oldPrimaryKey: oldPrimaryKey,
                newPrimaryKey: newPrimaryKey,
                foreignKeys: foreignKeys,
                uuidFunction: uuidFunction
            )
        }
    }
#endif
