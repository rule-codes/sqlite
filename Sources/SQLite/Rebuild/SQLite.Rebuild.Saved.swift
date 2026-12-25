#if SQL
    internal import SQLite_SQL

    extension SQLite.Rebuild {
        struct Saved: Sendable {
            let object: SQLite.Rebuild.Object

            let name: String

            let statement: String
        }
    }
#endif
