internal import SQLite_SQL

extension SQLite {
    struct Footprint: Sendable {
        var reads = Region()
        var writes = Region()

        var effect: SQLite.Connection.Core.Effect?
    }
}

extension SQLite.Footprint {
    var isEmpty: Bool { reads.isEmpty && writes.isEmpty }

    mutating func formUnion(_ other: Self) {
        reads.formUnion(other.reads)
        writes.formUnion(other.writes)
        guard let added = other.effect else { return }
        if effect == nil { effect = added } else { effect?.formUnion(added) }
    }
}
