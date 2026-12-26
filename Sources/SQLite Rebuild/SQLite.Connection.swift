#if SQL
    internal import ISO_9075_3
    internal import SQL
    public import SQLite
    public import SQLite_Handle_Error
    internal import SQLite_SQL

    extension SQLite.Connection {
        public borrowing func rebuild(_ rebuilds: [SQLite.Rebuild]) throws(SQLite.Rebuild.Error) {
            guard try SQLite.Rebuild.Engine.number(self, "PRAGMA foreign_keys") == 0 else { throw .foreignKeysEnforced }
            do throws(ISO.`9075`.`3`.Failure<SQLite.Rebuild.Error>) {
                try savepoint { () throws(SQLite.Rebuild.Error) -> SQL.Completion in
                    try SQLite.Rebuild.Engine.replace(self, rebuilds)
                    return .commit
                }
            } catch {
                switch error {
                case .database(let error): throw .database(SQLite.Error(error))
                case .body(let error): throw error
                }
            }
        }
    }
#endif
