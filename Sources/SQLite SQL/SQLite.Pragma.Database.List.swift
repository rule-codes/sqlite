public import SQL
import SQL_Macros

extension SQLite.Pragma.Database {
    @Table
    @frozen public struct List {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "databases" }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment { "pragma_database_list()" }

        @Column("seq") public let sequence: Int

        public let name: String

        public let file: String
    }
}
