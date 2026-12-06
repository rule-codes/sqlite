#if Observation
    // A consumer of swift-sqlite, as an app or a domain package is one: it imports the Institute's modules only, never the
    // driver. That this target compiles is the evidence that the whole workflow below needs no driver type.
    import Cardinal
    import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Macros
    import SQL_Migrations
    import SQLite
    import Testing

    #if CloudKit && canImport(CloudKit)
        import CloudKit
        @_spi(Testing) import SQLite_CloudKit
        @_spi(Testing) import SQLite_CloudKit_Test_Support
    #endif

    @Table("items")
    private struct Item: Equatable, Identifiable {
        let id: String
        var title = ""
        var isDone = false
    }

    extension Item {
        static var migrator: SQL.Migrator<SQLite.Database> {
            var migrator = SQL.Migrator<SQLite.Database>()
            migrator.register("Create items") { connection throws(ISO.`9075`.Error) in
                _ = try connection.execute(
                    """
                    CREATE TABLE "items" (
                      "id" TEXT PRIMARY KEY NOT NULL,
                      "title" TEXT NOT NULL ON CONFLICT REPLACE DEFAULT '',
                      "isDone" INTEGER NOT NULL ON CONFLICT REPLACE DEFAULT 0
                    ) STRICT
                    """
                )
            }
            return migrator
        }

        static func database() async throws(ISO.`9075`.Error) -> SQLite.Database {
            let database: SQLite.Database
            do throws(SQLite.Error) {
                database = try SQLite.Database()
            } catch {
                throw ISO.`9075`.Error(error)
            }
            do throws(SQL.Migrator<SQLite.Database>.Error) {
                try await migrator.migrate(database)
            } catch {
                switch error {
                case .database(let error), .migration(_, let error): throw error
                case .duplicate(let name), .missing(let name): throw .execution("migration \(name): \(error)")
                }
            }
            try await database.write { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                try connection.seed {
                    Item(id: "a", title: "Groceries")
                    Item(id: "b", title: "Taxes", isDone: true)
                }
            }
            return database
        }
    }

    @MainActor
    @Suite(.timeLimit(.minutes(5))) struct `Consumer Tests` {
        @Test func `migrates, seeds and executes typed statements`() async throws {
            let database = try await Item.database()
            try await database.write { connection in
                try Item.insert { Item(id: "c", title: "Dentist") }.execute(connection)
                try Item.find("a").update { $0.isDone = true }.execute(connection)
            }
            let (done, count, dentist) = try await database.read { connection in
                (
                    try Item.where(\.isDone).order(by: \.id).select(\.id).fetch.all(connection),
                    try Item.fetch.count(connection),
                    try Item.find(connection, key: "c")
                )
            }
            #expect(done == ["a", "b"])
            #expect(count == 3)
            #expect(dentist == Item(id: "c", title: "Dentist"))
        }

        @Test func `a typed write throws the call-level interface's diagnostic, its state and its result code`() async throws {
            let database = try await Item.database()
            do throws(ISO.`9075`.Error) {
                try await database.write { connection throws(ISO.`9075`.Error) in
                    try Item.insert { Item(id: "a", title: "Duplicate") }.execute(connection)
                }
                Issue.record("A duplicate primary key was inserted")
            } catch {
                guard case .diagnostic(let diagnostic) = error else {
                    Issue.record("expected a diagnostic, got \(error)")
                    return
                }
                #expect(diagnostic.state == .integrityConstraintViolation)
                #expect(SQLite.Error.Code(diagnostic) == .constraint(.primary))
            }
            let count = try await database.read { connection in try Item.fetch.count(connection) }
            #expect(count == 2)
        }

        @Test func `observes with SQLite.Observed.All`() async throws {
            let database = try await Item.database()
            @SQLite.Observed.All(Item.order(by: \.id), database: database) var items: [Item]
            #expect(items.map(\.id) == ["a", "b"])
            try await database.write { connection in
                try Item.insert { Item(id: "c") }.execute(connection)
            }
            #expect(items.map(\.id) == ["a", "b", "c"])
        }

        #if CloudKit && canImport(CloudKit)
            @Test func `starts a sync engine and sends what it writes`() async throws {
                let mock = SQLite.Sync.Engine.Mock()
                let database = try await Item.database()
                let engine = try await SQLite.Sync.Engine(for: database, tables: Item.self, mock: mock)
                try await engine.start()
                await engine.receive(.signIn(currentUser: CKRecord.ID(recordName: "_user")))
                try await database.write { connection in
                    try Item.insert { Item(id: "c", title: "Dentist") }.execute(connection)
                }
                try await engine.send()
                #expect(
                    mock.records(in: engine.zone).map(\.recordID.recordName).sorted() == ["a:items", "b:items", "c:items"]
                )
            }
        #endif
    }
#endif
