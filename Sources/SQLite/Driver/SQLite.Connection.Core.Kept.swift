internal import SQLite_SQL

extension SQLite.Connection.Core {
    /// A prepared statement that is kept, and what it reads and writes.
    @unsafe
    struct Kept {
        let pointer: OpaquePointer
        var footprint: SQLite.Footprint
    }
}
