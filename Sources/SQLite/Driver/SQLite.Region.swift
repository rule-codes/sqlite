extension SQLite {
    /// Tables, by name: the ones a statement reads, or the ones it writes. The database a table is in is not part of
    /// its name here, so two tables with one name in two attached databases count as one.
    struct Region: Sendable {
        var tables: Set<String> = []

        /// What has no table to name: a change to the schema, a pragma that sets a value, an attached database.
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
