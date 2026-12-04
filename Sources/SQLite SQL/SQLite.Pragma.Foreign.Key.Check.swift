public import SQL
import SQL_Macros

extension SQLite.Pragma.Foreign.Key {
    /// A foreign-key constraint violation in the current database.
    @Table
    public struct Check: Sendable {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "foreignKeyChecks" }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment { "pragma_foreign_key_check()" }

        /// The child table containing the violation.
        public let table: String

        /// The row identifier of the violating child row.
        public let rowid: Int

        /// The referenced parent table.
        public let parent: String

        /// The violated constraint's index in the child table's foreign-key list.
        @Column("fkid") public let index: Int
    }
}
