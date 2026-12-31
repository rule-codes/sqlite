#if SQL
    public import SQL
    import SQL_Macros

    extension SQLite.Pragma.Foreign.Key {
        @Table
        @frozen public struct List<Base: SQL.Table> {
            public static var primary: SQL.Primary {
                SQL.Primary(name: "list", correlation: "\(Base.primary.name)ForeignKeys", fragment: "pragma_foreign_key_list(\(text: Base.primary.name))")
            }

            public let id: Int

            @Column("seq") public let sequence: Int

            public let table: String

            public let from: String

            public let to: String

            @Column("on_update") public let update: Action

            @Column("on_delete") public let delete: Action

            public let match: String
        }
    }

    extension SQLite.Pragma.Foreign.Key.List: Swift.Equatable where Base: Swift.Equatable {}
    extension SQLite.Pragma.Foreign.Key.List: Swift.Hashable where Base: Swift.Hashable {}
#endif
