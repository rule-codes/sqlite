#if SQL
    internal import SQLite_SQL

    extension SQLite.Connection.Core.Effect {
        enum Savepoint: Sendable {
            case opened(String)

            case released(String)

            case undone(String)
        }
    }

    extension SQLite.Connection.Core.Effect.Savepoint {
        init(operation: String, name: String) {
            switch operation {
            case "BEGIN": self = .opened(name.folded)
            case "RELEASE": self = .released(name.folded)
            default: self = .undone(name.folded)
            }
        }
    }
#endif
