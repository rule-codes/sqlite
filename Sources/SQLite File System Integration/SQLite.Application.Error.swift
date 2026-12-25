#if SQL
    public import File_System
    public import SQL
    public import SQL_Migrations
    public import SQLite
    public import SQLite_SQL

    extension SQLite.Application {
        public enum Error: Swift.Error, Equatable, Sendable {
            case support(File.Path.Error)
            case folder(File.System.Create.Directory.Error)
            case open(SQLite.Error)
            case migration(SQL.Migrator<SQLite.Database>.Error)
        }
    }
#endif
