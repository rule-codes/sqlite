public import ISO_9075_Foundation
public import SQL

extension SQLite.Function {
    /// A function that SQL calls once per row.
    public protocol Scalar<Input, Output>: SQLite.Function.`Protocol` {
        // swift-linter:disable:next untyped throws
        // REASON: the requirement is witnessed by @DatabaseFunction code that calls the user's function, which may throw any error; SQLite reports it as text.
        func invoke(_ decoder: inout some SQL.Query.Decoder) throws -> ISO.`9075`.Value
    }
}

extension SQLite.Function.Scalar {
    @_disfavoredOverload
    public func callAsFunction<each T: SQL.Query.Expression>(
        _ input: repeat each T
    ) -> some SQL.Query.Expression<Output>
    where Input == (repeat (each T).QueryValue) {
        $_isSelecting.withValue(false) {
            SQL.Expression<Output>(
                "\(quote: name)(\([ISO.`9075`.Fragment](repeat each input).joined(separator: ", ")))"
            )
        }
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Function.Scalar")
    public typealias ScalarDatabaseFunction = Function.Scalar
}
