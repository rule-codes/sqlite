#if SQL
    import File_System
    import ISO_9075_3
    import SQL
    import SQL_Migrations
    import SQLite
    import SQLite_File_System_Integration
    import SQLite_SQL
    import SQLite_Test_Support
    import Testing

    #if canImport(Glibc)
        import Glibc
    #endif

    @Suite(.timeLimit(.minutes(1))) struct `SQLite.Application Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Integration {}
        @Suite(.timeLimit(.minutes(1))) struct `Edge Case` {}
    }

    extension `SQLite.Application Tests` {
        static var migrator: SQL.Migrator<SQLite.Database> {
            var migrator = SQL.Migrator<SQLite.Database>()
            migrator.register("Create notes") { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute(#"CREATE TABLE "notes" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL) STRICT"#)
            }
            return migrator
        }

        static func scratch() throws -> File.Path {
            try File.Path.Temporary.unique(prefix: "sqlite-application-")
        }

        static func name(_ text: String = "store.sqlite") throws -> File.Path.Component {
            try File.Path.Component(text)
        }

        static func count(_ database: SQLite.Database) async throws -> Int {
            try await database.read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int in
                try Int.row(connection, sql: #"SELECT COUNT(*) FROM "notes""#) ?? -1
            }
        }
    }

    extension `SQLite.Application Tests`.Integration {
        @Test func `a missing folder is made and the store is migrated before the first read`() async throws {
            let scratch = try `SQLite.Application Tests`.scratch()
            defer { try? File.System.Delete.delete(at: scratch, contents: .deleted) }
            let folder = scratch / (try `SQLite.Application Tests`.name("Support"))
            let database = try await SQLite.Database(
                folder: folder,
                name: try `SQLite.Application Tests`.name(),
                migrator: `SQLite.Application Tests`.migrator
            )
            defer { database.close() }
            #expect(database.path == folder / (try `SQLite.Application Tests`.name()))
            #expect(try await `SQLite.Application Tests`.count(database) == 0)
        }

        @Test func `opening again keeps the rows and applies no migration twice`() async throws {
            let scratch = try `SQLite.Application Tests`.scratch()
            defer { try? File.System.Delete.delete(at: scratch, contents: .deleted) }
            let first = try await SQLite.Database(
                folder: scratch,
                name: try `SQLite.Application Tests`.name(),
                migrator: `SQLite.Application Tests`.migrator
            )
            _ = try await first.execute(#"INSERT INTO "notes" ("text") VALUES ('kept')"#)
            first.close()
            let second = try await SQLite.Database(
                folder: scratch,
                name: try `SQLite.Application Tests`.name(),
                migrator: `SQLite.Application Tests`.migrator
            )
            defer { second.close() }
            #expect(try await `SQLite.Application Tests`.count(second) == 1)
        }
    }

    extension `SQLite.Application Tests`.`Edge Case` {
        @Test func `a file where the folder goes fails at the folder step`() async throws {
            let scratch = try `SQLite.Application Tests`.scratch()
            defer { try? File.System.Delete.delete(at: scratch, contents: .deleted) }
            let file = try await SQLite.Database(
                folder: scratch,
                name: try `SQLite.Application Tests`.name(),
                migrator: `SQLite.Application Tests`.migrator
            )
            file.close()
            let error = await #expect(throws: SQLite.Application.Error.self) {
                _ = try await SQLite.Database(
                    folder: scratch / (try `SQLite.Application Tests`.name()),
                    name: try `SQLite.Application Tests`.name(),
                    migrator: `SQLite.Application Tests`.migrator
                )
            }
            guard case .folder = error else {
                Issue.record("expected the folder step, got \(String(describing: error))")
                return
            }
        }

        @Test func `a folder where the file goes fails at the open step`() async throws {
            let scratch = try `SQLite.Application Tests`.scratch()
            defer { try? File.System.Delete.delete(at: scratch, contents: .deleted) }
            try File.System.Create.Directory.create(
                at: scratch / (try `SQLite.Application Tests`.name()),
                intermediates: .created
            )
            let error = await #expect(throws: SQLite.Application.Error.self) {
                _ = try await SQLite.Database(
                    folder: scratch,
                    name: try `SQLite.Application Tests`.name(),
                    migrator: `SQLite.Application Tests`.migrator
                )
            }
            guard case .open = error else {
                Issue.record("expected the open step, got \(String(describing: error))")
                return
            }
        }

        @Test func `a migrator that cannot run fails at the migration step`() async throws {
            let scratch = try `SQLite.Application Tests`.scratch()
            defer { try? File.System.Delete.delete(at: scratch, contents: .deleted) }
            var migrator = `SQLite.Application Tests`.migrator
            migrator.register("Create notes") { _ throws(ISO.`9075`.`3`.Error) in }
            let error = await #expect(throws: SQLite.Application.Error.self) {
                _ = try await SQLite.Database(
                    folder: scratch,
                    name: try `SQLite.Application Tests`.name(),
                    migrator: migrator
                )
            }
            #expect(error == .migration(.duplicate(name: "Create notes")))
        }
    }

    extension `SQLite.Application Tests`.Integration {
        @Test func `an application database is opened in the application support folder`() async throws {
            let support = try File.Path.Application.support
            let name = try `SQLite.Application Tests`.name("sqlite-application-\(UInt64.random(in: 0 ... .max)).sqlite")
            let database = try await SQLite.Database(application: name, migrator: `SQLite.Application Tests`.migrator)
            #expect(database.path?.string == Swift.String(support / name))
        }

        #if canImport(Glibc)
            @Test(.timeLimit(.minutes(1))) func `a data folder that is no path fails at the support step`() async {
                await #expect(processExitsWith: .exitCode(3)) {
                    unsafe setenv("XDG_DATA_HOME", "/data\u{01}", 1)
                    let name = try `SQLite.Application Tests`.name()
                    do throws(SQLite.Application.Error) {
                        _ = try await SQLite.Database(application: name, migrator: `SQLite.Application Tests`.migrator)
                    } catch {
                        exit(error == .support(.empty) ? 3 : 4)
                    }
                }
            }
        #endif
    }
#endif
