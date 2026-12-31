#if SQL
    public import SQL
    import SQL_Macros

    extension SQLite.Pragma.Table {
        @Table
        @frozen public struct Info<Base: SQL.Table> {
            public static var primary: SQL.Primary {
                SQL.Primary(name: "info", schema: Base.primary.schema, correlation: "\(Base.primary.name)TableInfo", fragment: "pragma_table_info(\(text: Base.primary.name))")
            }

            @Column("cid") public let columnID: Int

            public let name: String

            public let type: String

            @Column("notnull") public let isNotNull: Bool

            @Column("dflt_value") public let defaultValue: String?

            @Column("pk") public let isPrimaryKey: Bool
        }
    }

    extension SQLite.Pragma.Table.Info: Swift.Equatable where Base: Swift.Equatable {}
    extension SQLite.Pragma.Table.Info: Swift.Hashable where Base: Swift.Hashable {}
#endif
