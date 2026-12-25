#if SQL
    public import ISO_9075_3
    public import SQL
    public import SQLite_SQL

    extension SQL.Select where From: SQL::SQL.Table {
        @_disfavoredOverload
        public func sections<Key: SQL.Query.Representable, each J: SQL::SQL.Table>(
            _ connection: borrowing SQLite.Connection,
            @SQL.Sectioning<Key>.Builder by sectioning: (From.Definition, repeat (each J).Definition) -> SQL.Sectioning<Key>
        ) throws(ISO.`9075`.`3`.Error) -> [QueryValue.QueryOutput].Sections<Key.QueryOutput>
        where QueryValue: SQL.Query.Representable, Joins == (repeat each J), Key.QueryOutput: Hashable {
            try sectionedResults(connection, statement: self, by: sectioning(From.columns, repeat (each J).columns))
        }

        public func sections<Key: SQL.Query.Representable>(
            _ connection: borrowing SQLite.Connection,
            @SQL.Sectioning<Key>.Builder by sectioning: (From.Definition, Joins.Definition) -> SQL.Sectioning<Key>
        ) throws(ISO.`9075`.`3`.Error) -> [QueryValue.QueryOutput].Sections<Key.QueryOutput>
        where QueryValue: SQL.Query.Representable, Joins: SQL::SQL.Table, Key.QueryOutput: Hashable {
            try sectionedResults(connection, statement: self, by: sectioning(From.columns, Joins.columns))
        }

        public func sections<Key: SQL.Query.Representable>(
            _ connection: borrowing SQLite.Connection,
            by sectionKeyPath: KeyPath<From.Definition, some SQL.Query.Expression<Key>>
        ) throws(ISO.`9075`.`3`.Error) -> [QueryValue.QueryOutput].Sections<Key.QueryOutput>
        where QueryValue: SQL.Query.Representable, Joins == (), Key.QueryOutput: Hashable {
            try sections(connection, by: { $0[keyPath: sectionKeyPath] })
        }
    }

    private func sectionedResults<Value: SQL.Query.Representable, From: SQL::SQL.Table, each J: SQL::SQL.Table, Key: SQL.Query.Representable>(
        _ connection: borrowing SQLite.Connection,
        statement: SQL.Select<Value, From, (repeat each J)>,
        by sectioning: SQL.Sectioning<Key>
    ) throws(ISO.`9075`.`3`.Error) -> [Value.QueryOutput].Sections<Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        let sectioned: SQL.Select<(Value, Key), From, (repeat each J)> = statement.sectioned(by: sectioning)
        return [Value.QueryOutput].Sections(sectioned: try SQL.Expression(sectioned.query, as: (Value, Key).self).fetch.all(connection))
    }
#endif
