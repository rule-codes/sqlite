#if SQL
    internal import ISO_9075_3
    public import SQL
    import SQL_Test
    public import SQLite
    public import SQLite_SQL
    public import Snapshot

    extension Snapshot.Strategy where Output == Swift.String {
        @_disfavoredOverload
        public static func rows<each V: SQL.Query.Representable>(
            in database: SQLite.Database,
            drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
        ) -> Self
        where Input: SQL::SQL.Statement<(repeat each V)>, repeat (each V).QueryOutput: Sendable {
            .rows(
                { (statement: Input) throws(ISO.`9075`.`3`.Error) in
                    let query = statement.query
                    return try database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                        try SQL.Expression(query, as: (repeat each V).self).fetch.all(connection)
                    }
                },
                drawing: drawing
            )
        }

        @_disfavoredOverload
        public static func rows<each V: SQL.Query.Representable>(
            writing database: SQLite.Database,
            drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
        ) -> Self
        where Input: SQL::SQL.Statement<(repeat each V)>, repeat (each V).QueryOutput: Sendable {
            .rows(
                { (statement: Input) throws(ISO.`9075`.`3`.Error) in
                    let query = statement.query
                    do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                        return try database.write(onCaller: {
                            (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                            try SQL.Expression(query, as: (repeat each V).self).fetch.all(connection)
                        })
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
        where
            Input: SQL.Query.Select,
            Input.QueryValue == (),
            Input.Joins == (repeat each J),
            Input.From.QueryOutput: Sendable,
            repeat (each J).QueryOutput: Sendable
        {
            .rows(
                { (statement: Input) throws(ISO.`9075`.`3`.Error) in
                    let query = statement.star().query
                    return try database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                        try SQL.Expression(query, as: (Input.From, repeat each J).self).fetch.all(connection)
                    }
                },
                drawing: drawing
            )
        }

        public static func rows<each J: SQL::SQL.Table>(
            writing database: SQLite.Database,
            drawing: @escaping @Sendable (Any) -> Swift.String? = { _ in nil }
        ) -> Self
        where
            Input: SQL.Query.Select,
            Input.QueryValue == (),
            Input.Joins == (repeat each J),
            Input.From.QueryOutput: Sendable,
            repeat (each J).QueryOutput: Sendable
        {
            .rows(
                { (statement: Input) throws(ISO.`9075`.`3`.Error) in
                    let query = statement.star().query
                    do throws(ISO.`9075`.`3`.Failure<ISO.`9075`.`3`.Error>) {
                        return try database.write(onCaller: {
                            (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                            try SQL.Expression(query, as: (Input.From, repeat each J).self).fetch.all(connection)
                        })
                    } catch {
                        throw error.error
                    }
                },
                drawing: drawing
            )
        }
    }
#endif
