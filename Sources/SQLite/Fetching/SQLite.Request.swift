public import ISO_9075_Call_Level_Interface
internal import SQL
public import SQLite_SQL

extension SQLite {
    public protocol Request<Value>: Sendable {
        associatedtype Value

        func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Value
    }
}
