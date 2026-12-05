import ISO_9075_Foundation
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

    @available(*, deprecated, message: "rewrite: trigger($0, existing: $1 ? .ignored : .rejected, after: $2)")
    public static func createTemporaryTrigger(
        _ name: String? = nil,
        ifNotExists: Bool = false,
        after operation: SQLite.Temporary.Trigger<Self>.Operation,
        fileID: StaticString = #fileID,
        line: UInt = #line,
        column: UInt = #column
    ) -> SQLite.Temporary.Trigger<Self> {
        trigger(
            name,
            existing: ifNotExists ? .ignored : .rejected,
            after: operation,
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

    @available(*, deprecated, message: "rewrite: trigger($0, existing: $1 ? .ignored : .rejected, before: $2)")
    public static func createTemporaryTrigger(
        _ name: String? = nil,
        ifNotExists: Bool = false,
        before operation: SQLite.Temporary.Trigger<Self>.Operation,
        fileID: StaticString = #fileID,
        line: UInt = #line,
        column: UInt = #column
    ) -> SQLite.Temporary.Trigger<Self> {
        trigger(
            name,
            existing: ifNotExists ? .ignored : .rejected,
            before: operation,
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

    @available(*, deprecated, message: "rewrite: trigger($0, existing: $1 ? .ignored : .rejected, insteadOf: $2)")
    public static func createTemporaryTrigger(
        _ name: String? = nil,
        ifNotExists: Bool = false,
        insteadOf operation: SQLite.Temporary.Trigger<Self>.Operation,
        fileID: StaticString = #fileID,
        line: UInt = #line,
        column: UInt = #column
    ) -> SQLite.Temporary.Trigger<Self> {
        trigger(
            name,
            existing: ifNotExists ? .ignored : .rejected,
            insteadOf: operation,
            fileID: fileID,
            line: line,
            column: column
        )
    }

    public static func view<Selection: SQL.PartialSelectStatement>(
        existing: SQLite.Handling = .rejected,
        as select: Selection
    ) -> SQLite.Temporary.View<Self, Selection>
    where Selection.QueryValue == Columns.QueryValue {
        SQLite.Temporary.View(existing: existing, select: select)
    }

    @available(*, deprecated, message: "rewrite: view(existing: $0 ? .ignored : .rejected, as: $1)")
    public static func createTemporaryView<Selection: SQL.PartialSelectStatement>(
        ifNotExists: Bool = false,
        as select: Selection
    ) -> SQLite.Temporary.View<Self, Selection>
    where Selection.QueryValue == Columns.QueryValue {
        view(existing: ifNotExists ? .ignored : .rejected, as: select)
    }
}
