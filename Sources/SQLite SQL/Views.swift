public import ISO_9075_Foundation
public import SQL

extension SQL.Table {
    public static func createTemporaryView<Selection: SQL.PartialSelectStatement>(
        ifNotExists: Bool = false,
        as select: Selection
    ) -> SQLite.TemporaryView<Self, Selection>
    where Selection.QueryValue == Columns.QueryValue {
        SQLite.TemporaryView(ifNotExists: ifNotExists, select: select)
    }
}

extension SQLite {
    public struct TemporaryView<View: SQL.Table, Selection: SQL.PartialSelectStatement>: SQL.Statement
    where Selection.QueryValue == View {
        public typealias QueryValue = ()
        public typealias From = Never

        fileprivate let ifNotExists: Bool
        fileprivate let select: Selection

        public func drop(ifExists: Bool = false) -> some SQL.Statement<()> {
            var query: ISO.`9075`.Fragment = "DROP VIEW"
            if ifExists {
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
            if ifNotExists {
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
}
