#if SQL
    public import SQL

    extension SQL.Query.Expression where QueryValue == String {
        public func glob(_ pattern: some StringProtocol) -> some SQL.Query.Expression<Bool> {
            SQL.Query.Binary<Bool>(lhs: self, operator: "GLOB", rhs: "\(pattern)")
        }

        public func instr(_ occurrence: some SQL.Query.Expression<QueryValue>) -> some SQL.Query.Expression<Int> {
            SQL.Query.Function<Int>("instr", self, occurrence)
        }
    }
#endif
