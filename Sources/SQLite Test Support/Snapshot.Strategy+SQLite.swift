internal import ISO_9075_Call_Level_Interface
public import SQL
import SQL_Test_Support
public import SQLite
public import Snapshot

extension Snapshot.Strategy where Output == Swift.String {
    @_disfavoredOverload
    public static func rows<each V: SQL.Query.Representable>(
        in database: SQLite.Database,
        drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Input: SQL::SQL.Statement<(repeat each V)> {
        .rows(
            { (statement: Input) throws(ISO.`9075`.Error) in
                let query = statement.query
                return try database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                    Carried(try SQL.Expression(query, as: (repeat each V).self).fetch.all(connection))
                }.rows
            },
            drawing: drawing
        )
    }

    @_disfavoredOverload
    public static func rows<each V: SQL.Query.Representable>(
        writing database: SQLite.Database,
        drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Input: SQL::SQL.Statement<(repeat each V)> {
        .rows(
            { (statement: Input) throws(ISO.`9075`.Error) in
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

    public static func rows<each J: SQL::SQL.Table>(
        in database: SQLite.Database,
        drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Input: SQL.Query.Select, Input.QueryValue == (), Input.Joins == (repeat each J) {
        .rows(
            { (statement: Input) throws(ISO.`9075`.Error) in
                let query = statement.star().query
                return try database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                    Carried(try SQL.Expression(query, as: (Input.From, repeat each J).self).fetch.all(connection))
                }.rows
            },
            drawing: drawing
        )
    }

    public static func rows<each J: SQL::SQL.Table>(
        writing database: SQLite.Database,
        drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
    ) -> Self
    where Input: SQL.Query.Select, Input.QueryValue == (), Input.Joins == (repeat each J) {
        .rows(
            { (statement: Input) throws(ISO.`9075`.Error) in
                let query = statement.star().query
                do throws(ISO.`9075`.Failure<ISO.`9075`.Error>) {
                    return try database.write(onCaller: {
                        (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                        Carried(try SQL.Expression(query, as: (Input.From, repeat each J).self).fetch.all(connection))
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
