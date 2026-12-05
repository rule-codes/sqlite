internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

/// A statement whose last column is the section's name, and whose rows come ordered by it.
struct Sectioned<QueryValue: SQL.Query.Representable> where QueryValue.QueryOutput: Sendable {
    let query: ISO.`9075`.Fragment
}

extension Sectioned: SQLite.Request {
    func fetch(
        _ connection: borrowing SQLite.Connection
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, String?> {
        SQLite.Sections(
            sectioned: try SQL.Expression(query, as: (QueryValue, String?).self).fetch.all(connection)
        )
    }
}
