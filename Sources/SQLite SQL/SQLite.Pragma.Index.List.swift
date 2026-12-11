public import SQL
import SQL_Macros

extension SQLite.Pragma.Index {
    @Table
    @frozen public struct List<Base: SQL.Table> {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "\(Base.tableName)Indices" }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment {
            "pragma_index_list(\(text: Base.tableName))"
        }

        @Column("seq") public let sequence: Int

        public let name: String

        @Column("unique") public let isUnique: Bool

        public let origin: String

        @Column("partial") public let isPartial: Bool
    }
}
