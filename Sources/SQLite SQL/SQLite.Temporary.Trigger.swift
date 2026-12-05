public import ISO_9075_Foundation
public import SQL
import Time

extension SQLite.Temporary {
    public struct Trigger<On: SQL.Table>: Sendable, SQL.Statement {
        let name: String?
        let existing: SQLite.Handling
        let operation: Operation
        let when: When
        let fileID: StaticString
        let line: UInt
        let column: UInt
    }
}

extension SQLite.Temporary.Trigger {
    public typealias From = Never
    public typealias Joins = ()
    public typealias QueryValue = ()

    public func drop(missing: SQLite.Handling = .rejected) -> some SQL.Statement<()> {
        var query: ISO.`9075`.Fragment = "DROP TRIGGER"
        if missing == .ignored {
            query.append(" IF EXISTS")
        }
        query.append(" \(triggerName)")
        return SQL.Expression(query)
    }

    @available(*, deprecated, message: "rewrite: drop(missing: $0 ? .ignored : .rejected)")
    public func drop(ifExists: Bool) -> some SQL.Statement<()> {
        drop(missing: ifExists ? .ignored : .rejected)
    }

    public var query: ISO.`9075`.Fragment {
        var query: ISO.`9075`.Fragment = "CREATE TEMPORARY TRIGGER"
        if existing == .ignored {
            query.append(" IF NOT EXISTS")
        }
        query.append("\(.newlineOrSpace)\(triggerName.indented())")
        query.append("\(.newlineOrSpace)\(when.fragment) \(operation)")
        return query.compiled(statementType: "CREATE TEMPORARY TRIGGER")
    }

    private var triggerName: ISO.`9075`.Fragment {
        "\(quote: name ?? "\(operation.description)_on_\(On.tableName)@\(fileID):\(line):\(column)")"
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Temporary.Trigger")
    public typealias TemporaryTrigger<On: SQL.Table> = Temporary.Trigger<On>
}

@TaskLocal public var _isCreatingTemporaryTrigger = false
