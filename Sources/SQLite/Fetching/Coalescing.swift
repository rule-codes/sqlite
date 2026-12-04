internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

struct Coalescing<Wrapped: Sendable, Base: SQLite.FetchKeyRequest<Wrapped?>> {
    let base: Base
    let value: Wrapped
}

extension Coalescing: SQLite.FetchKeyRequest {
    func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Wrapped {
        try base.fetch(connection) ?? value
    }
}
