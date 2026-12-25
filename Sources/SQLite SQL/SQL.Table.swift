#if SQL
    import ISO_9075_2
    public import SQL

    extension SQL.Table {
        public static func trigger(
            _ name: String? = nil,
            existing: SQLite.Handling = .rejected,
            after operation: SQLite.Temporary.Trigger<Self>.Operation,
            fileID: StaticString = #fileID,
            line: UInt = #line,
            column: UInt = #column
        ) -> SQLite.Temporary.Trigger<Self> {
            SQLite.Temporary.Trigger(
                name: name,
                existing: existing,
                operation: operation,
                when: .after,
                fileID: fileID,
                line: line,
                column: column
            )
        }

        public static func trigger(
            _ name: String? = nil,
            existing: SQLite.Handling = .rejected,
            before operation: SQLite.Temporary.Trigger<Self>.Operation,
            fileID: StaticString = #fileID,
            line: UInt = #line,
            column: UInt = #column
        ) -> SQLite.Temporary.Trigger<Self> {
            SQLite.Temporary.Trigger(
                name: name,
                existing: existing,
                operation: operation,
                when: .before,
                fileID: fileID,
                line: line,
                column: column
            )
        }

        public static func trigger(
            _ name: String? = nil,
            existing: SQLite.Handling = .rejected,
            insteadOf operation: SQLite.Temporary.Trigger<Self>.Operation,
            fileID: StaticString = #fileID,
            line: UInt = #line,
            column: UInt = #column
        ) -> SQLite.Temporary.Trigger<Self> {
            SQLite.Temporary.Trigger(
                name: name,
                existing: existing,
                operation: operation,
                when: .insteadOf,
                fileID: fileID,
                line: line,
                column: column
            )
        }

        public static func view<Selection: SQL.Query.Partial>(
            existing: SQLite.Handling = .rejected,
            as select: Selection
        ) -> SQLite.Temporary.View<Self, Selection>
        where Selection.QueryValue == Columns.QueryValue {
            SQLite.Temporary.View(existing: existing, select: select)
        }
    }
#endif
