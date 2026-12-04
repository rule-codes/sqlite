public import ISO_9075_Call_Level_Interface
internal import SQL
public import SQLite_SQL

extension SQLite {
    /// What an observed fetch reads: one value, from one connection, in one transaction.
    ///
    /// `fetch` runs again after every committed write, on the writer, and must only read.
    public protocol FetchKeyRequest<Value>: Sendable {
        associatedtype Value

        func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Value
    }
}

struct StatementValue<QueryValue: SQL.QueryRepresentable> {
    let query: ISO.`9075`.Fragment
}

extension StatementValue: SQLite.FetchKeyRequest {
    func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> QueryValue.QueryOutput? {
        try SQL.Expression(query, as: QueryValue.self).fetch.one(connection)
    }
}

struct Coalescing<Wrapped: Sendable, Base: SQLite.FetchKeyRequest<Wrapped?>> {
    let base: Base
    let value: Wrapped
}

extension Coalescing: SQLite.FetchKeyRequest {
    func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Wrapped {
        try base.fetch(connection) ?? value
    }
}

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

/// A statement whose last column is the section's name, and whose rows come ordered by it.
struct Sectioned<QueryValue: SQL.QueryRepresentable> where QueryValue.QueryOutput: Sendable {
    let query: ISO.`9075`.Fragment
}

extension Sectioned: SQLite.FetchKeyRequest {
    func fetch(
        _ connection: borrowing SQLite.Connection
    ) throws(ISO.`9075`.Error) -> SQLite.ResultsSectionCollection<QueryValue.QueryOutput, String?> {
        SQLite.ResultsSectionCollection(
            sectioned: try SQL.Expression(query, as: (QueryValue, String?).self).fetch.all(connection)
        )
    }
}
