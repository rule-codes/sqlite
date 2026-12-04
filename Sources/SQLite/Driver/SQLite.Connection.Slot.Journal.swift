internal import SQLite_SQL

extension SQLite.Connection.Slot {
    enum Journal {
        /// Sets the write-ahead log, where readers do not wait for the writer.
        case writeAheadLog
        /// Leaves the journal mode as the file has it: a read-only connection cannot change it.
        case asFound
    }
}
