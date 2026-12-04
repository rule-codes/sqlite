import ISO_9075_Foundation
import SQL

extension SQLite.Function {
    /// A function that a connection can register and SQL can call.
    public protocol `Protocol`<Input, Output> {
        associatedtype Input

        associatedtype Output

        var name: String { get }

        var argumentCount: Int? { get }

        var isDeterministic: Bool { get }
    }
}

extension SQLite {
    @available(*, deprecated, renamed: "Function.Protocol")
    public typealias DatabaseFunction = Function.`Protocol`
}
