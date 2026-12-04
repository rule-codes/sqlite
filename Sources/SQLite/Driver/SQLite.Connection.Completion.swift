public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQLite.Connection {
    /// How a savepoint or transaction ends.
    public enum Completion: Sendable {
        case commit
        case rollback
    }
}
