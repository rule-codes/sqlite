public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQLite {
    /// No row has the primary key that `find` was given. `find` no longer throws it: it throws a diagnostic whose
    /// state is SQLSTATE `02000`, no data.
    @available(*, deprecated, message: "rewrite: catch the ISO.`9075`.Error whose diagnostic state is SQLSTATE 02000")
    public struct NotFound: Swift.Error, Hashable, Sendable {
        public init() {}
    }
}

extension ISO.`9075`.Diagnostic {
    /// What `find` throws when no row has its primary key: SQLSTATE `02000`, no data.
    fileprivate static var absent: Self {
        Self(state: State(rawValue: "02000") ?? .generalError, message: "no row has the primary key")
    }
}

extension SQL.SelectStatement where QueryValue == (), From: SQL::SQL.PrimaryKeyedTable, Joins == () {
    /// The row with `primaryKey`; throws a diagnostic with SQLSTATE `02000`, no data, when there is none.
    public func find(
        _ connection: borrowing SQLite.Connection,
        key primaryKey: some SQL.QueryExpression<From.PrimaryKey>
    ) throws(ISO.`9075`.Error) -> From.QueryOutput {
        guard let record = try asSelect().find(primaryKey).fetch.one(connection) else {
            throw .diagnostic(.absent)
        }
        return record
    }
}

extension SQL::SQL.PrimaryKeyedTable {
    /// The row with `primaryKey`; throws a diagnostic with SQLSTATE `02000`, no data, when there is none.
    public static func find(
        _ connection: borrowing SQLite.Connection,
        key primaryKey: some SQL.QueryExpression<PrimaryKey>
    ) throws(ISO.`9075`.Error) -> QueryOutput {
        try all.find(connection, key: primaryKey)
    }
}
