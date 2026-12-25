#if SQL
    public import SQLite_SQL

    extension SQLite {
        public protocol Transaction<Value>: Sendable {
            associatedtype Value

            associatedtype Failure: Swift.Error

            func run(_ connection: borrowing SQLite.Connection) throws(Failure) -> Value
        }
    }
#endif
