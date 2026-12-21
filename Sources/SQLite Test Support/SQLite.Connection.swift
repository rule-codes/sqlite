internal import ISO_9075
public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite
public import SQLite_SQL

extension SQLite.Connection {
    public func execute<each Argument: SQL.Query.Bindable>(sql: String, arguments: repeat each Argument) throws(ISO.`9075`.Error) {
        let values = ISO.`9075`.Fragment.values(repeat each arguments)
        if values.isEmpty {
            try execute(script: sql)
        } else {
            try SQL.Expression(ISO.`9075`.Fragment(text: sql, arguments: values)).execute(self)
        }
    }
}
