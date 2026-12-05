public import ISO_9075_Foundation
public import SQL

extension SQLite.Function {
    /// A function that SQL calls once per group, over the values of the group's rows.
    public protocol Aggregate<Input, Output>: SQLite.Function.`Protocol` {
        associatedtype Element = Input

        // swift-linter:disable:next untyped throws
        // REASON: the requirement is witnessed by @DatabaseFunction code that calls the user's function, which may throw any error; SQLite reports it as text.
        func step(_ decoder: inout some SQL.QueryDecoder) throws -> Element

        // swift-linter:disable:next untyped throws
        // REASON: the requirement is witnessed by @DatabaseFunction code that calls the user's function, which may throw any error; SQLite reports it as text.
        func invoke(_ arguments: some Swift.Sequence<Element>) throws -> ISO.`9075`.Value
    }
}

extension SQLite.Function.Aggregate {
    @_disfavoredOverload
    public func callAsFunction(
        _ input: some SQL.QueryExpression<Input>,
        duplicates: SQLite.Duplicates = .kept,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input: SQL.QueryBindable {
        $_isSelecting.withValue(false) {
            SQL.AggregateFunctionExpression<Output>(name, distinct: duplicates.isDistinct, input, filter: filter)
        }
    }

    @_disfavoredOverload
    @available(*, deprecated, message: "rewrite: callAsFunction($0, duplicates: $1 ? .removed : .kept, filter: $2)")
    public func callAsFunction(
        _ input: some SQL.QueryExpression<Input>,
        distinct isDistinct: Bool,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input: SQL.QueryBindable {
        callAsFunction(input, duplicates: isDistinct ? .removed : .kept, filter: filter)
    }

    @_disfavoredOverload
    public func callAsFunction(
        _ input: some SQL.QueryExpression<Input>,
        duplicates: SQLite.Duplicates = .kept,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input: SQL.QueryBindable {
        $_isSelecting.withValue(false) {
            SQL.AggregateFunctionExpression<Output>(
                name,
                distinct: duplicates.isDistinct,
                input,
                order: order,
                filter: filter
            )
        }
    }

    @_disfavoredOverload
    @available(
        *,
        deprecated,
        message: "rewrite: callAsFunction($0, duplicates: $1 ? .removed : .kept, order: $2, filter: $3)"
    )
    public func callAsFunction(
        _ input: some SQL.QueryExpression<Input>,
        distinct isDistinct: Bool,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input: SQL.QueryBindable {
        callAsFunction(input, duplicates: isDistinct ? .removed : .kept, order: order, filter: filter)
    }

    @_disfavoredOverload
    public func callAsFunction<each T: SQL.QueryExpression>(
        _ input: repeat each T,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input == (repeat (each T).QueryValue) {
        $_isSelecting.withValue(false) {
            SQL.AggregateFunctionExpression<Output>(name, repeat each input, filter: filter)
        }
    }

    @_disfavoredOverload
    public func callAsFunction<each T: SQL.QueryExpression>(
        _ input: repeat each T,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input == (repeat (each T).QueryValue) {
        $_isSelecting.withValue(false) {
            SQL.AggregateFunctionExpression<Output>(name, repeat each input, order: order, filter: filter)
        }
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Function.Aggregate")
    public typealias AggregateDatabaseFunction = Function.Aggregate
}
