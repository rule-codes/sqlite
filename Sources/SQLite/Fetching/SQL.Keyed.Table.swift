public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQL::SQL.Keyed.Table {
    /// The row with `primaryKey`; throws a diagnostic with SQLSTATE `02000`, no data, when there is none.
    public static func find(
        _ connection: borrowing SQLite.Connection,
        key primaryKey: some SQL.Query.Expression<PrimaryKey>
    ) throws(ISO.`9075`.Error) -> QueryOutput {
        try all.find(connection, key: primaryKey)
    }
}
