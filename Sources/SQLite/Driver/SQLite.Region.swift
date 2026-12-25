#if SQL
    internal import SQLite_SQL

    extension SQLite {
        struct Region: Sendable {
            var tables: Set<String> = []

            var everything = false
        }
    }

    extension SQLite.Region {
        var isEmpty: Bool { !everything && tables.isEmpty }

        mutating func formUnion(_ other: Self) {
            everything = everything || other.everything
            if !other.tables.isEmpty { tables.formUnion(other.tables) }
        }

        func intersects(_ other: Self) -> Bool {
            if isEmpty || other.isEmpty { return false }
            return everything || other.everything || !tables.isDisjoint(with: other.tables)
        }
    }
#endif
