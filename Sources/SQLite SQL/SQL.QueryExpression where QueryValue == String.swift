public import SQL

extension SQL.QueryExpression where QueryValue == String {
    public func glob(_ pattern: some StringProtocol) -> some SQL.QueryExpression<Bool> {
        SQL.BinaryOperator<Bool>(lhs: self, operator: "GLOB", rhs: "\(pattern)")
    }

    public func instr(_ occurrence: some SQL.QueryExpression<QueryValue>) -> some SQL.QueryExpression<Int> {
        SQL.QueryFunction<Int>("instr", self, occurrence)
    }
}
