#if SQL
    public import SQL

    extension SQLite.Pragma.Journal {
        @frozen public enum Mode: String, SQL.Query.Bindable, Sendable {
            case delete

            case truncate

            case persist

            case memory

            case wal

            case off
        }
    }

    extension SQLite.Pragma.Journal.Mode {
        public static var get: some SQL.Statement<Self> {
            SQL.Expression("PRAGMA journal_mode")
        }

        public static func set(_ mode: Self) -> some SQL.Statement<Self> {
            SQL.Expression("PRAGMA journal_mode = \(raw: mode.rawValue)")
        }
    }
#endif
