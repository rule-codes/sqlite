#if SQL
    public import SQLite_SQL

    extension SQLite {
        @frozen public struct Commit: Sendable, Hashable {
            public let tables: [String: Change]
        }
    }
#endif
