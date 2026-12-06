public import ISO_9075_Call_Level_Interface
internal import ISO_9075_Foundation
public import SQL
public import SQLite

extension SQLite.Connection {
    /// Runs `sql`, binding each `?` outside quotes to the next of `arguments`. Without arguments, `sql` may hold several
    /// statements, run in order.
    public func execute<each Argument: SQL.Query.Bindable>(sql: String, arguments: repeat each Argument) throws(ISO.`9075`.Error) {
        let values = ISO.`9075`.Fragment.values(repeat each arguments)
        if values.isEmpty {
            try execute(script: sql)
        } else {
            try SQL.Expression(ISO.`9075`.Fragment(text: sql, arguments: values)).execute(self)
        }
    }
}
