#if SQL
    internal import SQLite_SQL

    extension SQLite.Connection.Core {
        struct Ledger {
            let followed: Set<String>

            private var reported: Int64 = 0

            private var statement = SQLite.Commit.Tally()

            private var levels: [(name: String, tally: SQLite.Commit.Tally)] = [("", SQLite.Commit.Tally())]

            init(followed: Set<String>) { self.followed = followed }
        }
    }

    extension SQLite.Connection.Core.Ledger {
        mutating func report(_ row: SQLite.Commit.Row, _ id: Int64, in table: String, of database: String) {
            reported += 1
            let table = table.folded
            guard followed.contains(table) else { return }
            if database == "main" {
                statement.add(row, id, in: table)
            } else {
                statement.whole.insert(table)
            }
        }

        mutating func mark(changed: Int64) -> SQLite.Connection.Core.Mark {
            defer { statement = SQLite.Commit.Tally() }
            return SQLite.Connection.Core.Mark(outer: statement, changed: changed, reported: reported)
        }

        mutating func settle(
            _ mark: SQLite.Connection.Core.Mark,
            _ footprint: SQLite.Footprint,
            changed total: Int64,
            readonly: Bool,
            failed: Bool
        ) {
            var tally = statement
            statement = mark.outer
            let changed = total - mark.changed
            if !readonly, changed > 0 || !failed {
                tally.everything = footprint.writes.everything
                if changed != reported - mark.reported {
                    tally.whole.formUnion(footprint.writes.tables.map(\.folded))
                }
                if changed > 0, let effect = footprint.effect { tally.whole.formUnion(effect.unreported) }
                keep(tally)
            }
            if !failed, let savepoint = footprint.effect?.savepoint { apply(savepoint) }
        }

        private mutating func keep(_ tally: SQLite.Commit.Tally) { levels[levels.endIndex - 1].tally.add(tally) }

        private mutating func apply(_ savepoint: SQLite.Connection.Core.Effect.Savepoint) {
            switch savepoint {
            case .opened(let name): levels.append((name, SQLite.Commit.Tally()))

            case .released(let name):
                guard let index = levels.lastIndex(where: { $0.name == name }) else { return }
                let released = Array(levels[index...])
                levels.removeSubrange(index...)
                for level in released { keep(level.tally) }

            case .undone(let name):
                guard let index = levels.lastIndex(where: { $0.name == name }) else { return }
                levels.removeSubrange((index + 1)...)
                levels[index].tally = SQLite.Commit.Tally()
            }
        }

        mutating func take() -> SQLite.Commit.Tally {
            let taken = levels
            levels = [("", SQLite.Commit.Tally())]
            return taken.dropFirst().reduce(into: taken[0].tally) { $0.add($1.tally) }
        }

        mutating func undo() {
            statement = SQLite.Commit.Tally()
            levels = [("", SQLite.Commit.Tally())]
        }
    }
#endif
