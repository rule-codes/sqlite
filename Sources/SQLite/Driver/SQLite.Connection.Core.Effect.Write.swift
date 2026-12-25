#if SQL
    internal import SQLite_SQL

    extension SQLite.Connection.Core.Effect {
        struct Write: Sendable, Hashable {
            let table: String

            let column: String?

            let trigger: String?
        }
    }
#endif
