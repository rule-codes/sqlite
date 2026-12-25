#if SQL
    internal import ISO_9075_3
    internal import SQL
    internal import SQLite_SQL

    struct Single<QueryValue: SQL.Query.Representable> {
        let query: ISO.`9075`.`2`.Fragment
    }

    extension Single: SQLite.Request {
        func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> QueryValue.QueryOutput? {
            try SQL.Expression(query, as: QueryValue.self).fetch.one(connection)
        }
    }
#endif
