#if SQL
    public import ISO_9075_3
    public import SQL
    public import SQLite_SQL

    extension SQL::SQL.Keyed.Table {
        public static func find(
            _ connection: borrowing SQLite.Connection,
            key primaryKey: some SQL.Query.Expression<PrimaryKey>
        ) throws(ISO.`9075`.`3`.Error) -> QueryOutput {
            try all.find(connection, key: primaryKey)
        }
    }
#endif
