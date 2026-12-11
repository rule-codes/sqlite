internal import SQLite_SQL

extension SQLite.Connection.Core {
    @unsafe
    struct Kept {
        let pointer: OpaquePointer
        var footprint: SQLite.Footprint
    }
}
