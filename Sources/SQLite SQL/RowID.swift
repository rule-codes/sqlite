public import SQL

extension SQL.TableDefinition {
    public var rowid: some SQL.QueryExpression<Int> {
        SQL.Expression(
            """
            \(QueryValue.self)."rowid"
            """
        )
    }
}
