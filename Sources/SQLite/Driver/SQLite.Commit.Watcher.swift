#if SQL
    internal import SQLite_SQL

    extension SQLite.Commit {
        final class Watcher: Sendable {
            let tables: [(asked: String, folded: String)]

            let continuation: AsyncStream<SQLite.Commit>.Continuation

            init(_ tables: [String], _ continuation: AsyncStream<SQLite.Commit>.Continuation) {
                self.tables = tables.map { ($0, $0.folded) }
                self.continuation = continuation
            }
        }
    }

    extension SQLite.Commit.Watcher {
        func give(_ tally: SQLite.Commit.Tally, followed: Set<String>, written: SQLite.Region) {
            let written = written.everything ? nil : Set(written.tables.map(\.folded))
            var changed: [String: SQLite.Commit.Change] = [:]
            for table in tables {
                if followed.contains(table.folded) {
                    changed[table.asked] = tally.change(of: table.folded)
                } else if written?.contains(table.folded) ?? true {
                    changed[table.asked] = .whole
                }
            }
            if !changed.isEmpty { continuation.yield(SQLite.Commit(tables: changed)) }
        }
    }
#endif
