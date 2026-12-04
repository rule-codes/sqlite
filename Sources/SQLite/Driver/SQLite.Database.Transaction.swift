public import SQLite_SQL

extension SQLite.Database {
    /// Whether a write runs inside a transaction that the database opens for it.
    public enum Transaction: Sendable, Hashable {
        /// The database opens a transaction around the body: it commits when the body returns and rolls back when
        /// it throws.
        case opened
        /// The body runs outside of any transaction: what it executes commits statement by statement.
        case omitted
    }
}

extension SQLite.Database.Transaction {
    /// The scope the writer runs the body in.
    var scope: SQLite.Connection.Slot.Scope {
        switch self {
        case .opened: .write
        case .omitted: .bare
        }
    }
}
