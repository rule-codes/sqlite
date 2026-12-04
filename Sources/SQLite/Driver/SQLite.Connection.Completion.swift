public import SQLite_SQL

extension SQLite.Connection {
    /// How a savepoint or transaction ends.
    public enum Completion: Sendable {
        case commit
        case rollback
    }
}
