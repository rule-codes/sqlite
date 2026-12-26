#if SQL
    internal import SQLite_SQL

    extension SQLite.Rebuild {
        struct Column: Sendable {
            let name: String

            let type: String

            let key: Bool

            let generated: Bool
        }
    }
#endif
