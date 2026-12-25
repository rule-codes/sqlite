#if SQL
    public import File_System
    public import SQL
    public import SQL_Migrations
    public import SQLite
    public import SQLite_SQL

    extension SQLite.Database {
        public init(
            application name: File.Path.Component,
            migrator: SQL.Migrator<SQLite.Database>,
            configuration: SQLite.Configuration = SQLite.Configuration()
        ) async throws(SQLite.Application.Error) {
            let support: File.Path
            do throws(File.Path.Error) {
                support = try File.Path.Application.support
            } catch {
                throw .support(error)
            }
            try await self.init(folder: support, name: name, migrator: migrator, configuration: configuration)
        }

        public init(
            folder: File.Path,
            name: File.Path.Component,
            migrator: SQL.Migrator<SQLite.Database>,
            configuration: SQLite.Configuration = SQLite.Configuration()
        ) async throws(SQLite.Application.Error) {
            do throws(File.System.Create.Directory.Error) {
                try File.System.Create.Directory.create(at: folder, intermediates: .created)
            } catch {
                throw .folder(error)
            }
            let database: SQLite.Database
            do throws(SQLite.Error) {
                database = try SQLite.Database(path: folder / name, configuration: configuration)
            } catch {
                throw .open(error)
            }
            do throws(SQL.Migrator<SQLite.Database>.Error) {
                try await migrator.migrate(database)
            } catch {
                throw .migration(error)
            }
            self = database
        }
    }
#endif
