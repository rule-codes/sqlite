extension SQLite {
    /// What statements read and what they write, as SQLite reports it while it compiles them: a table that a
    /// trigger or a foreign key action writes is in it, and a table that a statement could write is in it also when
    /// it changes no row.
    struct Footprint: Sendable {
        var reads = Region()
        var writes = Region()
    }
}

extension SQLite.Footprint {
    var isEmpty: Bool { reads.isEmpty && writes.isEmpty }

    mutating func formUnion(_ other: Self) {
        reads.formUnion(other.reads)
        writes.formUnion(other.writes)
    }
}
