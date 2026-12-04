public import ISO_9075_Foundation
public import SQL
public import Time

extension SQL.Table {
    public static func createTemporaryTrigger(
        _ name: String? = nil,
        ifNotExists: Bool = false,
        after operation: SQLite.TemporaryTrigger<Self>.Operation,
        fileID: StaticString = #fileID,
        line: UInt = #line,
        column: UInt = #column
    ) -> SQLite.TemporaryTrigger<Self> {
        SQLite.TemporaryTrigger(
            name: name,
            ifNotExists: ifNotExists,
            operation: operation,
            when: .after,
            fileID: fileID,
            line: line,
            column: column
        )
    }

    public static func createTemporaryTrigger(
        _ name: String? = nil,
        ifNotExists: Bool = false,
        before operation: SQLite.TemporaryTrigger<Self>.Operation,
        fileID: StaticString = #fileID,
        line: UInt = #line,
        column: UInt = #column
    ) -> SQLite.TemporaryTrigger<Self> {
        SQLite.TemporaryTrigger(
            name: name,
            ifNotExists: ifNotExists,
            operation: operation,
            when: .before,
            fileID: fileID,
            line: line,
            column: column
        )
    }

    public static func createTemporaryTrigger(
        _ name: String? = nil,
        ifNotExists: Bool = false,
        insteadOf operation: SQLite.TemporaryTrigger<Self>.Operation,
        fileID: StaticString = #fileID,
        line: UInt = #line,
        column: UInt = #column
    ) -> SQLite.TemporaryTrigger<Self> {
        SQLite.TemporaryTrigger(
            name: name,
            ifNotExists: ifNotExists,
            operation: operation,
            when: .insteadOf,
            fileID: fileID,
            line: line,
            column: column
        )
    }
}

extension SQLite {
    public struct TemporaryTrigger<On: SQL.Table>: Sendable, SQL.Statement {
        fileprivate let name: String?
        fileprivate let ifNotExists: Bool
        fileprivate let operation: Operation
        fileprivate let when: When
        fileprivate let fileID: StaticString
        fileprivate let line: UInt
        fileprivate let column: UInt
    }
}

extension SQLite.TemporaryTrigger {
    public typealias From = Never
    public typealias Joins = ()
    public typealias QueryValue = ()

    fileprivate enum When: ISO.`9075`.Fragment {
        case before = "BEFORE"
        case after = "AFTER"
        case insteadOf = "INSTEAD OF"
    }

    public func drop(ifExists: Bool = false) -> some SQL.Statement<()> {
        var query: ISO.`9075`.Fragment = "DROP TRIGGER"
        if ifExists {
            query.append(" IF EXISTS")
        }
        query.append(" \(triggerName)")
        return SQL.Expression(query)
    }

    public var query: ISO.`9075`.Fragment {
        var query: ISO.`9075`.Fragment = "CREATE TEMPORARY TRIGGER"
        if ifNotExists {
            query.append(" IF NOT EXISTS")
        }
        query.append("\(.newlineOrSpace)\(triggerName.indented())")
        query.append("\(.newlineOrSpace)\(when.rawValue) \(operation)")
        return query.compiled(statementType: "CREATE TEMPORARY TRIGGER")
    }

    private var triggerName: ISO.`9075`.Fragment {
        "\(quote: name ?? "\(operation.description)_on_\(On.tableName)@\(fileID):\(line):\(column)")"
    }
}

@TaskLocal public var _isCreatingTemporaryTrigger = false
