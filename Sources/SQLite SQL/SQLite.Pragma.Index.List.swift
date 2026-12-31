#if SQL
    public import SQL
    import SQL_Macros

    extension SQLite.Pragma.Index {
        @Table
        @frozen public struct List<Base: SQL.Table> {
            public static var primary: SQL.Primary {
                SQL.Primary(name: "list", correlation: "\(Base.primary.name)Indices", fragment: "pragma_index_list(\(text: Base.primary.name))")
            }

            @Column("seq") public let sequence: Int

            public let name: String

            @Column("unique") public let isUnique: Bool

            public let origin: String

            @Column("partial") public let isPartial: Bool
        }
    }

    extension SQLite.Pragma.Index.List: Swift.Equatable where Base: Swift.Equatable {}
    extension SQLite.Pragma.Index.List: Swift.Hashable where Base: Swift.Hashable {}
#endif
