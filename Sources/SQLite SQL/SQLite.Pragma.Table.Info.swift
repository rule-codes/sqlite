public import SQL
import SQL_Macros

extension SQLite.Pragma.Table {
    @Table
    @frozen public struct Info<Base: SQL.Table> {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "\(Base.tableName)TableInfo" }
        public static var schemaName: String? { Base.schemaName }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment {
            "pragma_table_info(\(text: Base.tableName))"
        }

        @Column("cid") public let columnID: Int

        public let name: String

        public let type: String

        @Column("notnull") public let isNotNull: Bool

        @Column("dflt_value") public let defaultValue: String?

        @Column("pk") public let isPrimaryKey: Bool
    }
}
