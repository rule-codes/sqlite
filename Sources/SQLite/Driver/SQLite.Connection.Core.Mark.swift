#if SQL
    internal import SQLite_SQL

    extension SQLite.Connection.Core {
        struct Mark {
            let outer: SQLite.Commit.Tally

            let changed: Int64

            let reported: Int64
        }
    }
#endif
