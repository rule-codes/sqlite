public import ISO_9075_Call_Level_Interface
internal import ISO_9075_Foundation
public import SQL
public import SQLite

extension SQLite.Connection {
    /// Runs `sql`, binding each `?` outside quotes to the next of `arguments`. Without arguments, `sql` may hold several
    /// statements, run in order.
    // swift-linter:disable:next existential parameter
    // REASON: the values of one statement differ in type (text, integers, reals, blobs), as the `?` of its text do.
    public func execute(sql: String, arguments: [any SQL.QueryBindable] = []) throws(ISO.`9075`.Error) {
        if arguments.isEmpty {
            try execute(script: sql)
        } else {
            try SQL.Expression(ISO.`9075`.Fragment(text: sql, arguments: arguments.map(\.queryBinding))).execute(self)
        }
    }
}
