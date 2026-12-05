public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQL.Select where From: SQL::SQL.Table {
    @_disfavoredOverload
    public func sections<Key: SQL.Query.Representable, each J: SQL::SQL.Table>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.Sectioning<Key>.Builder by sectioning: (From.TableColumns, repeat (each J).TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.Query.Representable, Joins == (repeat each J), Key.QueryOutput: Hashable {
        try sectionedResults(connection, statement: self, by: sectioning(From.columns, repeat (each J).columns))
    }

    public func sections<Key: SQL.Query.Representable>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.Sectioning<Key>.Builder by sectioning: (From.TableColumns, Joins.TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.Query.Representable, Joins: SQL::SQL.Table, Key.QueryOutput: Hashable {
        try sectionedResults(connection, statement: self, by: sectioning(From.columns, Joins.columns))
    }

    public func sections<Key: SQL.Query.Representable>(
        _ connection: borrowing SQLite.Connection,
        by sectionKeyPath: KeyPath<From.TableColumns, some SQL.Query.Expression<Key>>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.Query.Representable, Joins == (), Key.QueryOutput: Hashable {
        try sections(connection, by: { $0[keyPath: sectionKeyPath] })
    }
}

private func sectionedResults<Value: SQL.Query.Representable, From: SQL::SQL.Table, each J: SQL::SQL.Table, Key: SQL.Query.Representable>(
    _ connection: borrowing SQLite.Connection,
    statement: SQL.Select<Value, From, (repeat each J)>,
    by sectioning: SQLite.Sectioning<Key>
) throws(ISO.`9075`.Error) -> SQLite.Sections<Value.QueryOutput, Key.QueryOutput>
where Key.QueryOutput: Hashable {
    SQLite.Sections(
        sectioned: try SQL.Expression(sectionedQuery(statement, sectioning), as: (Value, Key).self).fetch.all(connection)
    )
}

/// `statement` ordered by the section first, with the section as its last column.
func sectionedQuery<Value: SQL.Query.Representable, From: SQL::SQL.Table, each J: SQL::SQL.Table, Key: SQL.Query.Representable>(
    _ statement: SQL.Select<Value, From, (repeat each J)>,
    _ sectioning: SQLite.Sectioning<Key>
) -> ISO.`9075`.Fragment {
    let ordered: SQL.Select<Value, From, (repeat each J)> = sectionedOrder(of: From.self, sectioning) + statement
    let sectioned: SQL.Select<(Value, Key), From, (repeat each J)> = ordered + sectionedColumn(of: From.self, sectioning)
    return sectioned.query
}

func sectionedColumns<From: SQL::SQL.Table, Key: SQL.Query.Representable>(
    of _: From.Type,
    _ sectioning: SQLite.Sectioning<Key>
) -> SQL.Select<(From, Key), From, ()> {
    From.unscoped
        .select { ($0, SQL.Expression(sectioning.select, as: Key.self)) }
        .order { _ in SQL.Expression(sectioning.order) }
}

func sectionedColumn<From: SQL::SQL.Table, Key: SQL.Query.Representable>(
    of _: From.Type,
    _ sectioning: SQLite.Sectioning<Key>
) -> SQL.Select<Key, From, ()> {
    From.unscoped.select().select { _ in SQL.Expression(sectioning.select, as: Key.self) }
}

func sectionedOrder<From: SQL::SQL.Table, Key>(of _: From.Type, _ sectioning: SQLite.Sectioning<Key>) -> SQL.Select<(), From, ()> {
    From.unscoped.select().order { _ in SQL.Expression(sectioning.order) }
}

extension SQL.Select where From: SQL::SQL.Table {
    @available(*, deprecated, renamed: "sections(_:by:)")
    @_disfavoredOverload
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public func fetchAll<Key: SQL.QueryRepresentable, each J: SQL::SQL.Table>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.Sectioning<Key>.Builder sectionBy sectioning: (From.TableColumns, repeat (each J).TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.QueryRepresentable, Joins == (repeat each J), Key.QueryOutput: Hashable {
        try sectionedResults(connection, statement: self, by: sectioning(From.columns, repeat (each J).columns))
    }

    @available(*, deprecated, renamed: "sections(_:by:)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.Sectioning<Key>.Builder sectionBy sectioning: (From.TableColumns, Joins.TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.QueryRepresentable, Joins: SQL::SQL.Table, Key.QueryOutput: Hashable {
        try sections(connection, by: sectioning)
    }

    @available(*, deprecated, renamed: "sections(_:by:)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        sectionBy sectionKeyPath: KeyPath<From.TableColumns, some SQL.QueryExpression<Key>>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.QueryRepresentable, Joins == (), Key.QueryOutput: Hashable {
        try sections(connection, by: sectionKeyPath)
    }
}
