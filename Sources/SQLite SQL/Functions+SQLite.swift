public import Byte
import ISO_9075_Foundation
public import SQL

extension SQL.QueryExpression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped == String {
    public func groupConcat(
        _ separator: (some SQL.QueryExpression)? = String?.none,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            separator.map { [queryFragment, $0.queryFragment] } ?? [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func groupConcat(
        _ separator: (some SQL.QueryExpression)? = String?.none,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            separator.map { [queryFragment, $0.queryFragment] } ?? [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }

    public func groupConcat(
        distinct isDistinct: Bool,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            distinct: isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }

    public func groupConcat(
        distinct isDistinct: Bool,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<String?> {
        SQL.AggregateFunctionExpression<String?>(
            "group_concat",
            distinct: isDistinct,
            [queryFragment],
            order: order.queryFragment,
            filter: filter?.queryFragment
        )
    }
}

extension SQL.QueryExpression
where QueryValue: _OptionalPromotable, QueryValue._Optionalized.Wrapped: Numeric {
    public func total(
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Double> {
        SQL.AggregateFunctionExpression<Double>(
            "total",
            distinct: isDistinct,
            [queryFragment],
            filter: filter?.queryFragment
        )
    }
}

extension SQL.QueryExpression where QueryValue == String {
    public func glob(_ pattern: some StringProtocol) -> some SQL.QueryExpression<Bool> {
        SQL.BinaryOperator<Bool>(lhs: self, operator: "GLOB", rhs: "\(pattern)")
    }

    public func instr(_ occurrence: some SQL.QueryExpression<QueryValue>) -> some SQL.QueryExpression<Int> {
        SQL.QueryFunction<Int>("instr", self, occurrence)
    }
}

extension SQL.QueryExpression where QueryValue: SQL::_OptionalProtocol {
    public func ifnull<W>(
        _ other: some SQL.QueryExpression<W>
    ) -> some SQL.QueryExpression<W> where W == QueryValue.Wrapped {
        SQL.QueryFunction<W>("ifnull", self, other)
    }

    public func ifnull(
        _ other: some SQL.QueryExpression<QueryValue>
    ) -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("ifnull", self, other)
    }
}

extension SQL.QueryExpression where QueryValue: _OptionalPromotable<String?> {
    public func quote() -> some SQL.QueryExpression<QueryValue> {
        SQL.QueryFunction<QueryValue>("quote", self)
    }
}

extension SQL.QueryExpression where QueryValue == [Byte] {
    public func hex() -> some SQL.QueryExpression<String> {
        SQL.QueryFunction<String>("hex", self)
    }
}
