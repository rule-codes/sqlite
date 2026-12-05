public import SQL

extension SQLite.Pragma.Journal {
    /// A database's rollback-journal or write-ahead-log mode.
    public enum Mode: String, SQL.Query.Bindable, Sendable {
        /// Deletes the rollback journal at the conclusion of each transaction.
        case delete

        /// Truncates the rollback journal to zero bytes at the conclusion of each transaction.
        case truncate

        /// Leaves the rollback journal in place and invalidates its header after each transaction.
        case persist

        /// Stores the rollback journal in volatile memory.
        case memory

        /// Uses a write-ahead log.
        case wal

        /// Disables the rollback journal.
        case off
    }
}

extension SQLite.Pragma.Journal.Mode {
    /// A statement that reads the current journal mode of the main database.
    public static var get: some SQL.Statement<Self> {
        SQL.Expression("PRAGMA journal_mode")
    }

    /// Returns a statement that requests a journal mode and returns the mode SQLite actually selected.
    ///
    /// SQLite may retain the current mode when the requested transition is unavailable.
    public static func set(_ mode: Self) -> some SQL.Statement<Self> {
        SQL.Expression("PRAGMA journal_mode = \(raw: mode.rawValue)")
    }
}

extension SQLite.Pragma {
    @available(*, deprecated, renamed: "Journal.Mode")
    public typealias JournalMode = Journal.Mode
}
