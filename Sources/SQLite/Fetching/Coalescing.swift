#if SQL
    internal import ISO_9075_3
    internal import SQL
    internal import SQLite_SQL

    struct Coalescing<Wrapped: Sendable, Base: SQLite.Request<Wrapped?>> {
        let base: Base
        let value: Wrapped
    }

    extension Coalescing: SQLite.Request {
        func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Wrapped {
            try base.fetch(connection) ?? value
        }
    }
#endif
