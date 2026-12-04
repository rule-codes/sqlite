public import ISO_9075_Foundation
public import SQL

extension SQLite {
    public protocol DatabaseFunction<Input, Output> {
        associatedtype Input

        associatedtype Output

        var name: String { get }

        var argumentCount: Int? { get }

        var isDeterministic: Bool { get }
    }
}

extension SQLite {
    public protocol ScalarDatabaseFunction<Input, Output>: SQLite.DatabaseFunction {
        func invoke(_ decoder: inout some SQL.QueryDecoder) throws -> ISO.`9075`.Value
    }
}

extension SQLite.ScalarDatabaseFunction {
    @_disfavoredOverload
    public func callAsFunction<each T: SQL.QueryExpression>(
        _ input: repeat each T
    ) -> some SQL.QueryExpression<Output>
    where Input == (repeat (each T).QueryValue) {
        $_isSelecting.withValue(false) {
            SQL.Expression<Output>(
                "\(quote: name)(\([ISO.`9075`.Fragment](repeat each input).joined(separator: ", ")))"
            )
        }
    }
}

extension SQLite {
    public protocol AggregateDatabaseFunction<Input, Output>: SQLite.DatabaseFunction {
        associatedtype Element = Input

        func step(_ decoder: inout some SQL.QueryDecoder) throws -> Element

        func invoke(_ arguments: some Swift.Sequence<Element>) throws -> ISO.`9075`.Value
    }
}

extension SQLite.AggregateDatabaseFunction {
    @_disfavoredOverload
    public func callAsFunction(
        _ input: some SQL.QueryExpression<Input>,
        distinct isDistinct: Bool = false,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input: SQL.QueryBindable {
        $_isSelecting.withValue(false) {
            SQL.AggregateFunctionExpression<Output>(name, distinct: isDistinct, input, filter: filter)
        }
    }

    @_disfavoredOverload
    public func callAsFunction(
        _ input: some SQL.QueryExpression<Input>,
        distinct isDistinct: Bool = false,
        order: some SQL.QueryExpression,
        filter: (some SQL.QueryExpression<Bool>)? = Bool?.none
    ) -> some SQL.QueryExpression<Output>
    where Input: SQL.QueryBindable {
        $_isSelecting.withValue(false) {
            SQL.AggregateFunctionExpression<Output>(
                name,
                distinct: isDistinct,
                input,
                order: order,
                filter: filter
            )
        }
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

@_transparent
public func _columnWidth<T: SQL.QueryExpression>(_: T.Type) -> Int {
    T._columnWidth
}

@_transparent
public func _requireQueryRepresentable<T: SQL.QueryRepresentable>(_: T.Type) -> T.Type {
    T.self
}

public struct _DatabaseFunctionDeallocated: Swift.Error, CustomStringConvertible, Sendable {
    let message: String
    public init(_ message: String) {
        self.message = message
    }
}

extension _DatabaseFunctionDeallocated {
    public var description: String {
        message
    }
}
