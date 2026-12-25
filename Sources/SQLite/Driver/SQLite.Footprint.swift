#if SQL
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
            if let added = other.effect { effect = effect?.union(added) ?? added }
        }
    }
#endif
