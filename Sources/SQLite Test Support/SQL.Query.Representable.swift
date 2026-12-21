internal import ISO_9075
public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite
public import SQLite_SQL

extension SQL.Query.Representable {
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    public static func fetchAll<each Argument: SQL.Query.Bindable>(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: repeat each Argument
    ) throws(ISO.`9075`.Error) -> [QueryOutput] {
        try SQL.Expression<Self>(ISO.`9075`.Fragment(text: sql, binding: repeat each arguments)).fetch.all(connection)
    }

    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    public static func fetchOne<each Argument: SQL.Query.Bindable>(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: repeat each Argument
    ) throws(ISO.`9075`.Error) -> QueryOutput? {
        try SQL.Expression<Self>(ISO.`9075`.Fragment(text: sql, binding: repeat each arguments)).fetch.one(connection)
    }
}
