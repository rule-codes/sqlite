internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL

extension ISO.`9075`.Transaction {
    var scope: SQLite.Connection.Slot.Scope {
        switch self {
        case .opened: .write
        case .omitted: .bare
        }
    }
}
