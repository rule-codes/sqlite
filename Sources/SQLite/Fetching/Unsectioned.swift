internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

struct Unsectioned<QueryValue: SQL.QueryRepresentable> where QueryValue.QueryOutput: Sendable {
    let query: ISO.`9075`.Fragment
}

extension Unsectioned: SQLite.FetchKeyRequest {
    func fetch(
        _ connection: borrowing SQLite.Connection
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<QueryValue.QueryOutput, String?> {
        SQLite.ResultsSectionCollection(
            elements: try SQL.Expression(query, as: QueryValue.self).fetch.all(connection),
            sectionName: nil
        )
    }
}
