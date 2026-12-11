public import SQLite_SQL

extension SQLite.Database {
    @frozen public enum Transaction: Sendable, Hashable {
        case opened
        case omitted
    }
}

extension SQLite.Database.Transaction {
    var scope: SQLite.Connection.Slot.Scope {
        switch self {
        case .opened: .write
        case .omitted: .bare
        }
    }
}
