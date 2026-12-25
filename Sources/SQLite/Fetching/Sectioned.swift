#if SQL
    internal import ISO_9075_3
    internal import SQL
    internal import SQLite_SQL

    struct Sectioned<QueryValue: SQL.Query.Representable> where QueryValue.QueryOutput: Sendable {
        let query: ISO.`9075`.`2`.Fragment
    }

    extension Sectioned: SQLite.Request {
        func fetch(
            _ connection: borrowing SQLite.Connection
        ) throws(ISO.`9075`.`3`.Error) -> [QueryValue.QueryOutput].Sections<String?> {
            [QueryValue.QueryOutput].Sections(
                sectioned: try SQL.Expression(query, as: (QueryValue, String?).self).fetch.all(connection)
            )
        }
    }
#endif
