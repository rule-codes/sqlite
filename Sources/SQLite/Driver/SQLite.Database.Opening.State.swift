#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL

    extension SQLite.Database.Opening {
        enum State: Sendable {
            case opening(Task<Result<SQLite.Database, ISO.`9075`.`3`.Error>, Never>)
            case ended(Result<SQLite.Database, ISO.`9075`.`3`.Error>)
        }
    }
#endif
