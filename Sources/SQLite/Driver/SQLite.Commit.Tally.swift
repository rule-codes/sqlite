#if SQL
    internal import SQLite_SQL

    extension SQLite.Commit {
        struct Tally: Sendable {
            var rows: [String: [Int64: Row]] = [:]

            var whole: Set<String> = []

            var everything = false
        }
    }

    extension SQLite.Commit.Tally {
        mutating func add(_ row: SQLite.Commit.Row, _ id: Int64, in table: String) {
            let earlier = rows[table]?[id]
            rows[table, default: [:]][id] = earlier.map { $0.followed(by: row) } ?? row
        }

        mutating func add(_ later: Self) {
            everything = everything || later.everything
            whole.formUnion(later.whole)
            for (table, changed) in later.rows {
                if rows[table] == nil {
                    rows[table] = changed
                } else {
                    for (id, row) in changed { add(row, id, in: table) }
                }
            }
        }

        func change(of table: String) -> SQLite.Commit.Change? {
            if everything || whole.contains(table) { return .whole }
            guard let changed = rows[table], !changed.isEmpty else { return nil }
            return .rows(changed)
        }
    }
#endif
