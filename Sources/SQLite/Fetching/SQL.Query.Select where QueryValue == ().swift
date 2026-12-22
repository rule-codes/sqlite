public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQL.Query.Select where QueryValue == (), Joins == () {
    public func sections<Key: SQL.Query.Representable>(
        _ connection: borrowing SQLite.Connection,
        @SQL.Sectioning<Key>.Builder by sectioning: (From.Definition) -> SQL.Sectioning<Key>
    ) throws(ISO.`9075`.Error) -> [From.QueryOutput].Sections<Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        let sectioned: SQL.Select<(From, Key), From, ()> = sectioned(by: sectioning(From.columns))
        return [From.QueryOutput].Sections(sectioned: try sectioned.fetch.all(connection))
    }

    public func sections<Key: SQL.Query.Representable>(
        _ connection: borrowing SQLite.Connection,
        by sectionKeyPath: KeyPath<From.Definition, some SQL.Query.Expression<Key>>
    ) throws(ISO.`9075`.Error) -> [From.QueryOutput].Sections<Key.QueryOutput>
    where Key.QueryOutput: Hashable {
        try sections(connection, by: { $0[keyPath: sectionKeyPath] })
    }
}
