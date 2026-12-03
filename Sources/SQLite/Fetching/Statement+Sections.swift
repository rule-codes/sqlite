public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

/// The rows of a statement in sections: ordered by the section first, ascending unless the section is an ordering
/// term, and within a section in the statement's own order.
extension SQL.SelectStatement where QueryValue == (), Joins == () {
    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.SectionBuilder<Key> sectionBy sectioning: (From.TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<From.QueryOutput, Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        let sectioned: SQL.Select<(From, Key), From, ()> = sectionedColumns(of: From.self, sectioning(From.columns)) + asSelect()
        return SQLite.ResultsSectionCollection(sectioned: try sectioned.fetch.all(connection))
    }

    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        sectionBy sectionKeyPath: KeyPath<From.TableColumns, some SQL.QueryExpression<Key>>
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<From.QueryOutput, Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        try fetchAll(connection, sectionBy: { $0[keyPath: sectionKeyPath] })
    }
}

extension SQL.Select where From: SQL::SQL.Table {
    @_disfavoredOverload
    public func fetchAll<Key: SQL.QueryRepresentable, each J: SQL::SQL.Table>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.SectionBuilder<Key> sectionBy sectioning: (From.TableColumns, repeat (each J).TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.QueryRepresentable, Joins == (repeat each J), Key.QueryOutput: Hashable {
        try sectionedResults(connection, statement: self, sectionBy: sectioning(From.columns, repeat (each J).columns))
    }

    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.SectionBuilder<Key> sectionBy sectioning: (From.TableColumns, Joins.TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.QueryRepresentable, Joins: SQL::SQL.Table, Key.QueryOutput: Hashable {
        try sectionedResults(connection, statement: self, sectionBy: sectioning(From.columns, Joins.columns))
    }

    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        sectionBy sectionKeyPath: KeyPath<From.TableColumns, some SQL.QueryExpression<Key>>
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<QueryValue.QueryOutput, Key.QueryOutput>
    where QueryValue: SQL.QueryRepresentable, Joins == (), Key.QueryOutput: Hashable {
        try fetchAll(connection, sectionBy: { $0[keyPath: sectionKeyPath] })
    }
}

private func sectionedResults<Value: SQL.QueryRepresentable, From: SQL::SQL.Table, each J: SQL::SQL.Table, Key: SQL.QueryRepresentable>(
    _ connection: borrowing SQLite.Connection,
    statement: SQL.Select<Value, From, (repeat each J)>,
    sectionBy sectioning: SQLite.Sectioning<Key>
) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<Value.QueryOutput, Key.QueryOutput>
where Key.QueryOutput: Hashable {
    SQLite.ResultsSectionCollection(
        sectioned: try SQL.Expression(sectionedQuery(statement, sectioning), as: (Value, Key).self).fetch.all(connection)
    )
}

/// `statement` ordered by the section first, with the section as its last column.
func sectionedQuery<Value: SQL.QueryRepresentable, From: SQL::SQL.Table, each J: SQL::SQL.Table, Key: SQL.QueryRepresentable>(
    _ statement: SQL.Select<Value, From, (repeat each J)>,
    _ sectioning: SQLite.Sectioning<Key>
) -> ISO.`9075`.Fragment {
    let ordered: SQL.Select<Value, From, (repeat each J)> = sectionedOrder(of: From.self, sectioning) + statement
    let sectioned: SQL.Select<(Value, Key), From, (repeat each J)> = ordered + sectionedColumn(of: From.self, sectioning)
    return sectioned.query
}

extension SQLite {
    public struct Sectioning<Key>: Sendable {
        let select: ISO.`9075`.Fragment
        let order: ISO.`9075`.Fragment

        package init(_ expression: some SQL.QueryExpression) {
            select = expression.queryFragment
            order = expression.queryFragment
        }

        package init<Value>(_ orderingTerm: _OrderingTerm<Value>) {
            select = orderingTerm.baseQueryFragment
            order = orderingTerm.queryFragment
        }
    }
}

extension SQLite {
    @resultBuilder
    public enum SectionBuilder<Key> {
        public static func buildExpression(_ expression: some SQL.QueryExpression<Key>) -> SQLite.Sectioning<Key> {
            SQLite.Sectioning(expression)
        }

        public static func buildExpression(_ orderingTerm: _OrderingTerm<Key>) -> SQLite.Sectioning<Key> {
            SQLite.Sectioning(orderingTerm)
        }

        public static func buildBlock(_ component: SQLite.Sectioning<Key>) -> SQLite.Sectioning<Key> {
            component
        }

        public static func buildEither(first component: SQLite.Sectioning<Key>) -> SQLite.Sectioning<Key> {
            component
        }

        public static func buildEither(second component: SQLite.Sectioning<Key>) -> SQLite.Sectioning<Key> {
            component
        }
    }
}

func sectionedColumns<From: SQL::SQL.Table, Key: SQL.QueryRepresentable>(
    of _: From.Type,
    _ sectioning: SQLite.Sectioning<Key>
) -> SQL.Select<(From, Key), From, ()> {
    From.unscoped
        .select { ($0, SQL.Expression(sectioning.select, as: Key.self)) }
        .order { _ in SQL.Expression(sectioning.order) }
}

func sectionedColumn<From: SQL::SQL.Table, Key: SQL.QueryRepresentable>(
    of _: From.Type,
    _ sectioning: SQLite.Sectioning<Key>
) -> SQL.Select<Key, From, ()> {
    From.unscoped.asSelect().select { _ in SQL.Expression(sectioning.select, as: Key.self) }
}

func sectionedOrder<From: SQL::SQL.Table, Key>(of _: From.Type, _ sectioning: SQLite.Sectioning<Key>) -> SQL.Select<(), From, ()> {
    From.unscoped.asSelect().order { _ in SQL.Expression(sectioning.order) }
}
