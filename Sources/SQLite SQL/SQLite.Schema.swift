#if SQL
    import ISO_9075_2
    public import SQL
    import SQL_Macros

    extension SQLite {
        @Table("sqlite_schema")
        @frozen public struct Schema {
            public let type: String

            public let name: String

            @Column("tbl_name") public let table: String

            @Column("rootpage") public let page: Int?

            public let sql: String?
        }
    }

    extension SQLite.Schema {
        public static func contains(_ type: String, named name: String) -> some SQL.Statement<Bool> {
            SQL.Expression<Bool>("SELECT \(Self.where { $0.type.eq(type) && $0.name.eq(name) }.exists())")
        }

        public static var count: some SQL.Statement<Int> {
            Self.where { !$0.name.like("sqlite_%") }.count()
        }
    }

    extension SQLite.Schema: Swift.Equatable {}
    extension SQLite.Schema: Swift.Hashable {}
#endif
