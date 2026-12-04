internal import ISO_9075_Call_Level_Interface
public import SQL
import SQL_Test_Support
public import SQLite
public import Test

extension Test::Test.Snapshot.Strategy where Format == Swift.String {
    /// The rows the statement returns when read from `database`, drawn as SQL Test Support's `.rows` draws them,
    /// with `drawing` first.
    @_disfavoredOverload
    public static func rows<each V: SQL.QueryRepresentable>(
        in database: SQLite.Database,
        drawing: @escaping (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Value: SQL::SQL.Statement<(repeat each V)> {
        .rows(
            { (statement: Value) throws(ISO.`9075`.Error) in
                let query = statement.query
                return try database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                    Carried(try SQL.Expression(query, as: (repeat each V).self).fetch.all(connection))
                }.rows
            },
            drawing: drawing
        )
    }

    /// The rows the statement returns when run in a write on the writer's connection of `database`, which also sees
    /// what is attached to that connection alone. Followed reads are not told of what the statement changes.
    @_disfavoredOverload
    public static func rows<each V: SQL.QueryRepresentable>(
        writing database: SQLite.Database,
        drawing: @escaping (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Value: SQL::SQL.Statement<(repeat each V)> {
        .rows(
            { (statement: Value) throws(ISO.`9075`.Error) in
                let query = statement.query
                do throws(ISO.`9075`.Failure<ISO.`9075`.Error>) {
                    return try database.write(onCaller: {
                        (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                        Carried(try SQL.Expression(query, as: (repeat each V).self).fetch.all(connection))
                    }).rows
                } catch {
                    throw error.error
                }
            },
            drawing: drawing
        )
    }

    /// Every column of the selected tables, read from `database`.
    public static func rows<each J: SQL::SQL.Table>(
        in database: SQLite.Database,
        drawing: @escaping (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Value: SQL.SelectStatement, Value.QueryValue == (), Value.Joins == (repeat each J) {
        .rows(
            { (statement: Value) throws(ISO.`9075`.Error) in
                let query = statement.selectStar().query
                return try database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                    Carried(try SQL.Expression(query, as: (Value.From, repeat each J).self).fetch.all(connection))
                }.rows
            },
            drawing: drawing
        )
    }

    /// Every column of the selected tables, read in a write on the writer's connection of `database`.
    public static func rows<each J: SQL::SQL.Table>(
        writing database: SQLite.Database,
        drawing: @escaping (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Value: SQL.SelectStatement, Value.QueryValue == (), Value.Joins == (repeat each J) {
        .rows(
            { (statement: Value) throws(ISO.`9075`.Error) in
                let query = statement.selectStar().query
                do throws(ISO.`9075`.Failure<ISO.`9075`.Error>) {
                    return try database.write(onCaller: {
                        (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                        Carried(try SQL.Expression(query, as: (Value.From, repeat each J).self).fetch.all(connection))
                    }).rows
                } catch {
                    throw error.error
                }
            },
            drawing: drawing
        )
    }
}

// swift-linter:disable:next unconditional unchecked sendable
// REASON: rows on their way out of a read's body. The compiler does not see that the rows a read's body decodes are made there and share nothing with the
// connection, because `fetch.all` does not return them as `sending`. Each row is new, and only the caller reads them.
private struct Carried<Row>: @unchecked Sendable {
    let rows: [Row]

    init(_ rows: [Row]) {
        self.rows = rows
    }
}
