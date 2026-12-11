public import SQL
import SQL_Macros

extension SQLite.Pragma.Foreign.Key {
    @Table
    @frozen public struct List<Base: SQL.Table> {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "\(Base.tableName)ForeignKeys" }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment {
            "pragma_foreign_key_list(\(text: Base.tableName))"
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
