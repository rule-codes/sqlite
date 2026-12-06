public import ISO_9075_Call_Level_Interface
internal import ISO_9075_Foundation
public import SQL
public import SQLite

extension SQL.Query.Representable {
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    /// The first column of each row `sql` returns, as `Self`.
    public static func fetchAll<each Argument: SQL.Query.Bindable>(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: repeat each Argument
    ) throws(ISO.`9075`.Error) -> [QueryOutput] {
        try SQL.Expression<Self>(ISO.`9075`.Fragment(text: sql, binding: repeat each arguments)).fetch.all(connection)
    }

    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    /// The first column of the first row `sql` returns, as `Self`, or none when it returns no row.
    public static func fetchOne<each Argument: SQL.Query.Bindable>(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: repeat each Argument
    ) throws(ISO.`9075`.Error) -> QueryOutput? {
        try SQL.Expression<Self>(ISO.`9075`.Fragment(text: sql, binding: repeat each arguments)).fetch.one(connection)
    }
}
