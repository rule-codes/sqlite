public import SQL
import SQL_Macros

extension SQLite.Pragma.Foreign.Key {
    @Table
    @frozen public struct Check: Sendable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "foreignKeyChecks" }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment { "pragma_foreign_key_check()" }

        public let table: String

        public let rowid: Int

        public let parent: String

        @Column("fkid") public let index: Int
    }
}
