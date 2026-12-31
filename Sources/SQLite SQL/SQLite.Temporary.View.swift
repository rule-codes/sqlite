#if SQL
    public import ISO_9075_2
    public import SQL

    extension SQLite.Temporary {
        @frozen public struct View<View: SQL.Table, Selection: SQL.Query.Partial>: SQL.Statement
        where Selection.QueryValue == View {
            let existing: SQLite.Handling
            let select: Selection
        }
    }

    extension SQLite.Temporary.View {
        public typealias QueryValue = ()
        public typealias From = Never

        public func drop(missing: SQLite.Handling = .rejected) -> some SQL.Statement<()> {
            var query: ISO.`9075`.`2`.Fragment = "DROP VIEW"
            if missing == .ignored {
                query.append(" IF EXISTS")
            }
            query.append(" ")
            if let schema = View.primary.schema {
                query.append("\(quote: schema).")
            }
            query.append(View.primary.fragment)
            return SQL.Expression(query)
        }

        public var query: ISO.`9075`.`2`.Fragment {
            var query: ISO.`9075`.`2`.Fragment = "CREATE TEMPORARY VIEW"
            if existing == .ignored {
                query.append(" IF NOT EXISTS")
            }
            query.append(.newline)
            if let schema = View.primary.schema {
                query.append("\(quote: schema).")
            }
            query.append(View.primary.fragment)
            let columnNames: [ISO.`9075`.`2`.Fragment] = View.Definition.all
                .map { "\(quote: $0.name)" }
            query.append("\(.newline)(\(columnNames.joined(separator: ", ")))")
            query.append("\(.newline)AS")
            query.append("\(.newline)\(select)")
            return query.compiled(statementType: "CREATE TEMPORARY VIEW")
        }
    }

    extension SQLite.Temporary.View: Swift.Sendable where View: Swift.Sendable, Selection: Swift.Sendable {}
    extension SQLite.Temporary.View: Swift.Equatable where View: Swift.Equatable, Selection: Swift.Equatable {}
    extension SQLite.Temporary.View: Swift.Hashable where View: Swift.Hashable, Selection: Swift.Hashable {}
#endif
