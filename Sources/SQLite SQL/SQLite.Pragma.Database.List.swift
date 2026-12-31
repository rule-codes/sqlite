#if SQL
    public import SQL
    import SQL_Macros

    extension SQLite.Pragma.Database {
        @Table
        @frozen public struct List {
            public static var primary: SQL.Primary {
                SQL.Primary(name: "list", correlation: "databases", fragment: "pragma_database_list()")
            }

            @Column("seq") public let sequence: Int

            public let name: String

            public let file: String
        }
    }

    extension SQLite.Pragma.Database.List: Swift.Equatable {}
    extension SQLite.Pragma.Database.List: Swift.Hashable {}
#endif
