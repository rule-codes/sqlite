public import SQL
import SQL_Macros

extension SQLite.Pragma.Foreign.Key {
    /// A foreign-key constraint declared by a table.
    @Table
    public struct List<Base: SQL.Table> {
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableAlias, a requirement the sql package names.
        public static var tableAlias: String? { "\(Base.tableName)ForeignKeys" }
        // swift-linter:disable:next compound identifier
        // REASON: witness of SQL.Table.tableFragment, a requirement the sql package names.
        public static var tableFragment: ISO.`9075`.Fragment {
            "pragma_foreign_key_list(\(text: Base.tableName))"
        }

        /// The constraint's identifier.
        public let id: Int

        /// The column's position within a composite constraint.
        @Column("seq") public let sequence: Int

        /// The referenced table.
        public let table: String

        /// The child column.
        public let from: String

        /// The referenced parent column.
        public let to: String

        /// The action performed when the parent column is updated.
        @Column("on_update") public let update: Action

        /// The action performed when the parent row is deleted.
        @Column("on_delete") public let delete: Action

        /// The constraint's match clause.
        public let match: String
    }
}

extension SQLite.Pragma.Foreign.Key.List {
    @available(*, deprecated, renamed: "update")
    public var onUpdate: SQLite.Pragma.Foreign.Key.Action { update }

    @available(*, deprecated, renamed: "delete")
    public var onDelete: SQLite.Pragma.Foreign.Key.Action { delete }
}
