#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import SQL
    import SQL_Migrations
    import SQLite
    import SQLite_File_System_Integration
    import SQLite_SQL
    import Testing

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `a database is opened in a folder`() async throws {
            let folder = try File.Path.Temporary.unique(prefix: "sqlite-allocations-")
            defer { try? File.System.Delete.delete(at: folder, contents: .deleted) }
            let name = try File.Path.Component("store.sqlite")
            let migrator = SQL.Migrator<SQLite.Database>()
            let file = "sqlite-allocations-\(UInt64.random(in: 0 ... .max)).sqlite"
            let own = try File.Path.Component(file)
            let support = try File.Path.Application.support
            let files = try ["", "-shm", "-wal"].map { support / (try File.Path.Component(file + $0)) }
            defer { for file in files { try? File.System.Delete.delete(at: file, contents: .deleted) } }
            Self.record("SQLite.Database.init(application:migrator:configuration:)", expected: 640) {
                do throws(SQLite.Application.Error) { Benchmark.consume(try await SQLite.Database(application: own, migrator: migrator)) } catch { Issue.record(error) }
            }
            Self.record("SQLite.Database.init(folder:name:migrator:configuration:)", expected: 638) {
                do throws(SQLite.Application.Error) { Benchmark.consume(try await SQLite.Database(folder: folder, name: name, migrator: migrator)) } catch { Issue.record(error) }
            }
        }
    }
#endif
