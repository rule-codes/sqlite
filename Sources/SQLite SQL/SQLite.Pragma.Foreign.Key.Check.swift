#if SQL
    public import SQL
    import SQL_Macros

    extension SQLite.Pragma.Foreign.Key {
        @Table
        @frozen public struct Check {
            public static var primary: SQL.Primary {
                SQL.Primary(name: "check", correlation: "foreignKeyChecks", fragment: "pragma_foreign_key_check()")
            }

            public let table: String

            public let rowid: Int

            public let parent: String

            @Column("fkid") public let index: Int
        }
    }

    extension SQLite.Pragma.Foreign.Key.Check: Swift.Equatable {}
    extension SQLite.Pragma.Foreign.Key.Check: Swift.Hashable {}
#endif
