internal import SQLite_SQL

extension SQLite.Connection.Slot {
    /// What a scope does around its body.
    enum Scope {
        /// A deferred transaction on a connection that only reads.
        case read
        /// A deferred transaction on a connection that can write, which refuses writes for as long as it runs.
        case guardedRead
        /// An immediate transaction, committed when the body returns and rolled back when it throws.
        case write
        /// An immediate transaction that is always rolled back.
        case rollback
        /// No transaction.
        case bare
    }
}
