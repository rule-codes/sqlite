#if SQL
    internal import ISO_9075_3
    internal import SQL
    public import SQLite
    public import SQLite_Handle_Error
    internal import SQLite_SQL

    extension SQLite.Connection {
        public borrowing func rebuild(_ rebuilds: [SQLite.Rebuild]) throws(SQLite.Rebuild.Error) {
            guard try SQLite.Rebuild.Engine.number(self, "PRAGMA foreign_keys") == 0 else { throw .foreignKeysEnforced }
            try SQLite.Rebuild.Engine.savepoint(self) { () throws(SQLite.Rebuild.Error) -> SQL.Completion in
                try SQLite.Rebuild.Engine.replace(self, rebuilds)
                return .commit
            }
        }
    }
#endif
