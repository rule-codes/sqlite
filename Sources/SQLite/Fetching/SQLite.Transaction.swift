public import SQLite_SQL

extension SQLite {
    /// Statements that change a database together, with the deciding between them: the writing counterpart of a
    /// ``SQLite/Request``. A ``SQLite/Database/write(_:)`` runs it with `try transaction.run(connection)`, so what
    /// it reads and writes commits together or not at all.
    public protocol Transaction<Value>: Sendable {
        associatedtype Value

        /// What `run` throws: the database's `ISO.9075.Error`, or an error of the transaction's own.
        associatedtype Failure: Swift.Error

        func run(_ connection: borrowing SQLite.Connection) throws(Failure) -> Value
    }
}
