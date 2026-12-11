public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQL.Query.Select where QueryValue == (), From: SQL::SQL.Keyed.Table, Joins == () {
    public func find(
        _ connection: borrowing SQLite.Connection,
        key primaryKey: some SQL.Query.Expression<From.PrimaryKey>
    ) throws(ISO.`9075`.Error) -> From.QueryOutput {
        guard let record = try select().find(primaryKey).fetch.one(connection) else {
            throw .diagnostic(.absent)
        }
        return record
    }
}
