public import SQLite_SQL

extension SQLite.Error.Code {
    /// The kind of constraint an extended ``constraint`` result code names.
    public enum Constraint: Int32, Hashable, Sendable {
        /// `SQLITE_CONSTRAINT_CHECK`.
        case check = 1
        /// `SQLITE_CONSTRAINT_FOREIGNKEY`.
        case foreign = 3
        /// `SQLITE_CONSTRAINT_NOTNULL`.
        case nullability = 5
        /// `SQLITE_CONSTRAINT_PRIMARYKEY`.
        case primary = 6
        /// `SQLITE_CONSTRAINT_UNIQUE`.
        case unique = 8
    }
}
