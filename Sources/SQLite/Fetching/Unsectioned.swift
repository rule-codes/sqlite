internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

struct Unsectioned<QueryValue: SQL.Query.Representable> where QueryValue.QueryOutput: Sendable {
    let query: ISO.`9075`.Fragment
}

extension Unsectioned: SQLite.Request {
    func fetch(
        _ connection: borrowing SQLite.Connection
    ) throws(ISO.`9075`.Error) -> [QueryValue.QueryOutput].Sections<String?> {
        [QueryValue.QueryOutput].Sections(
            elements: try SQL.Expression(query, as: QueryValue.self).fetch.all(connection),
            sectionName: nil
        )
    }
}
