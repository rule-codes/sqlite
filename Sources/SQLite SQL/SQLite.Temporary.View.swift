public import ISO_9075_Foundation
public import SQL

extension SQLite.Temporary {
    public struct View<View: SQL.Table, Selection: SQL.PartialSelectStatement>: SQL.Statement
    where Selection.QueryValue == View {
        let existing: SQLite.Handling
        let select: Selection
    }
}

extension SQLite.Temporary.View {
    public typealias QueryValue = ()
    public typealias From = Never

    public func drop(missing: SQLite.Handling = .rejected) -> some SQL.Statement<()> {
        var query: ISO.`9075`.Fragment = "DROP VIEW"
        if missing == .ignored {
            query.append(" IF EXISTS")
        }
        query.append(" ")
        if let schemaName = View.schemaName {
            query.append("\(quote: schemaName).")
        }
        query.append(View.tableFragment)
        return SQL.Expression(query)
    }

    public var query: ISO.`9075`.Fragment {
        var query: ISO.`9075`.Fragment = "CREATE TEMPORARY VIEW"
        if existing == .ignored {
            query.append(" IF NOT EXISTS")
        }
        query.append(.newlineOrSpace)
        if let schemaName = View.schemaName {
            query.append("\(quote: schemaName).")
        }
        query.append(View.tableFragment)
        let columnNames: [ISO.`9075`.Fragment] = View.TableColumns.allColumns
            .map { "\(quote: $0.name)" }
        query.append("\(.newlineOrSpace)(\(columnNames.joined(separator: ", ")))")
        query.append("\(.newlineOrSpace)AS")
        query.append("\(.newlineOrSpace)\(select)")
        return query.compiled(statementType: "CREATE TEMPORARY VIEW")
    }
}

extension SQLite.Temporary.View {
    @available(*, deprecated, message: "rewrite: drop(missing: $0 ? .ignored : .rejected)")
    public func drop(ifExists: Bool) -> some SQL.Statement<()> {
        drop(missing: ifExists ? .ignored : .rejected)
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Temporary.View")
    public typealias TemporaryView<View: SQL.Table, Selection: SQL.PartialSelectStatement> =
        Temporary.View<View, Selection> where Selection.QueryValue == View
}
