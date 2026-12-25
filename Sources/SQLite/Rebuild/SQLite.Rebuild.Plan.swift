#if SQL
    internal import SQLite_SQL

    extension SQLite.Rebuild {
        struct Plan: Sendable {
            let rebuild: SQLite.Rebuild

            let table: String

            let old: SQLite.Rebuild.Shape

            let counter: Int64?

            let saved: [SQLite.Rebuild.Saved]
        }
    }

    extension SQLite.Rebuild.Plan {
        var temporary: String { "rebuild_new_" + table }
    }
#endif
