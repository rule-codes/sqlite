#if SQL
    import ISO_9075_2
    public import SQL
    import SQL_Macros

    extension SQLite {
        @Selection
        @frozen public struct Plan: Sendable, Equatable {
            public let id: Int

            public let parent: Int

            @Column("notused") public let reserved: Int

            public let detail: String
        }
    }

    extension SQLite.Plan {
        public static func of(_ statement: some SQL.Statement) -> some SQL.Statement<Self> {
            SQL.Expression<Self>("EXPLAIN QUERY PLAN \(statement.query)")
        }
    }

    extension SQLite.Plan: Swift.Hashable {}
#endif
