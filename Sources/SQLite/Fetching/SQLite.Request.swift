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
