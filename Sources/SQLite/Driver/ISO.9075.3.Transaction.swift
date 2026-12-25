#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL

    extension ISO.`9075`.`3`.Transaction {
        var scope: SQLite.Connection.Slot.Scope {
            switch self {
            case .opened: .write
            case .omitted: .bare
            }
        }
    }
#endif
