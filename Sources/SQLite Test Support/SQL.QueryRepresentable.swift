public import ISO_9075_Call_Level_Interface
internal import ISO_9075_Foundation
public import SQL
public import SQLite

extension SQL.Query.Representable {
    /// The first column of each row `sql` returns, as `Self`.
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    public static func fetchAll(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: [any SQL.Query.Bindable] = []
    ) throws(ISO.`9075`.Error) -> [QueryOutput] {
        try SQL.Expression<Self>(ISO.`9075`.Fragment(text: sql, arguments: arguments.map(\.queryBinding))).fetch.all(connection)
    }

    /// The first column of the first row `sql` returns, as `Self`, or none when it returns no row.
    // swift-linter:disable:next compound identifier
    // REASON: the words of `ISO.9075.Connection.fetchAll` and `fetchOne`, the call-level interface's own fetches, which these mirror for SQL text.
    public static func fetchOne(
        _ connection: borrowing SQLite.Connection,
        sql: String,
        arguments: [any SQL.Query.Bindable] = []
    ) throws(ISO.`9075`.Error) -> QueryOutput? {
        try SQL.Expression<Self>(ISO.`9075`.Fragment(text: sql, arguments: arguments.map(\.queryBinding))).fetch.one(connection)
    }
}
