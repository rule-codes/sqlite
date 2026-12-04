public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

/// The rows of a statement in sections: ordered by the section first, ascending unless the section is an ordering
/// term, and within a section in the statement's own order.
extension SQL.SelectStatement where QueryValue == (), Joins == () {
    public func sections<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.Sectioning<Key>.Builder by sectioning: (From.TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<From.QueryOutput, Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        let sectioned: SQL.Select<(From, Key), From, ()> = sectionedColumns(of: From.self, sectioning(From.columns)) + asSelect()
        return SQLite.Sections(sectioned: try sectioned.fetch.all(connection))
    }

    public func sections<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        by sectionKeyPath: KeyPath<From.TableColumns, some SQL.QueryExpression<Key>>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<From.QueryOutput, Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        try sections(connection, by: { $0[keyPath: sectionKeyPath] })
    }
}

extension SQL.SelectStatement where QueryValue == (), Joins == () {
    @available(*, deprecated, renamed: "sections(_:by:)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        @SQLite.Sectioning<Key>.Builder sectionBy sectioning: (From.TableColumns) -> SQLite.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<From.QueryOutput, Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        try sections(connection, by: sectioning)
    }

    @available(*, deprecated, renamed: "sections(_:by:)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public func fetchAll<Key: SQL.QueryRepresentable>(
        _ connection: borrowing SQLite.Connection,
        sectionBy sectionKeyPath: KeyPath<From.TableColumns, some SQL.QueryExpression<Key>>
    ) throws(ISO.`9075`.Error) -> SQLite.Sections<From.QueryOutput, Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        try sections(connection, by: sectionKeyPath)
    }
}
