#if SQL
    #if Observation && Dependencies
        import Dependency
        import ISO_9075_3
        import Observation
        import SQL
        import SQL_Macros
        import SQLite
        import SQLite_Dependency
        import SQLite_SQL
        import Standard_Library_Extensions_Test_Support
        import Testing

        @Table("notes")
        private struct Note: Equatable {
            let id: Int
            var title = ""
        }

        extension Note {
            static func database(_ titles: String...) async throws -> SQLite.Database {
                let database = try SQLite.Database()
                try await database.write { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                    _ = try connection.execute(#"CREATE TABLE "notes" ("id" INTEGER PRIMARY KEY NOT NULL, "title" TEXT NOT NULL) STRICT"#)
                    for (index, title) in titles.enumerated() {
                        try Note.insert { Note(id: index, title: title) }.execute(connection)
                    }
                }
                return database
            }
        }

        extension SQLite.Observed {
            @MainActor
            @Suite(.hang) struct `Default Database` {
                @Test func `the forms without database read the default database`() async throws {
                    let database = try await Note.database("Default")
                    withDependencies {
                        $0.defaultDatabase = SQLite.Database.Opening(database)
                    } operation: {
                        let all = SQLite.Observed.All<Note>(Note.all)
                        let one = SQLite.Observed.One<String?>(Note.select(\.title).limit(1))
                        #expect(all.projectedValue.failure == nil)
                        #expect(all.wrappedValue.map(\.title) == ["Default"])
                        #expect(one.wrappedValue == "Default")
                    }
                }

                @Test func `the bare form on a table reads the whole table`() async throws {
                    let database = try await Note.database("First", "Second")
                    withDependencies {
                        $0.defaultDatabase = SQLite.Database.Opening(database)
                    } operation: {
                        let all = SQLite.Observed.All<Note>()
                        #expect(all.projectedValue.failure == nil)
                        #expect(all.wrappedValue.map(\.title) == ["First", "Second"])
                    }
                }

                @Test func `every form of a fetched list and value reads the default database`() async throws {
                    let database = try await Note.database("First", "Second")
                    withDependencies {
                        $0.defaultDatabase = SQLite.Database.Opening(database)
                    } operation: {
                        let lists = [
                            SQLite.Observed.All<Note>(Note.all.select(\.self)),
                            SQLite.Observed.All<Note>(sectionBy: { _ in SQL.Expression<String?>(#""notes"."title""#) }),
                            SQLite.Observed.All<Note>(Note.all, sectionBy: { _ in SQL.Expression<String?>(#""notes"."title""#) }),
                            SQLite.Observed.All<Note>(Note.all.select(\.self), sectionBy: { _ in SQL.Expression<String?>(#""notes"."title""#) }),
                        ]
                        for list in lists { #expect(list.wrappedValue.map(\.title) == ["First", "Second"]) }
                        let one = SQLite.Observed.One<Int>(wrappedValue: 3, Note.all.select { _ in SQL.Expression<Int>("7") }.limit(1))
                        #expect(one.wrappedValue == 7)
                    }
                }

                @Test func `an explicit database wins over the default`() async throws {
                    let ambient = try await Note.database("Default")
                    let explicit = try await Note.database("Explicit")
                    withDependencies {
                        $0.defaultDatabase = SQLite.Database.Opening(ambient)
                    } operation: {
                        let all = SQLite.Observed.All<Note>(database: explicit)
                        #expect(all.wrappedValue.map(\.title) == ["Explicit"])
                    }
                }

                private static func opening(
                    to result: Result<SQLite.Database, ISO.`9075`.`3`.Error>
                ) -> (database: SQLite.Database.Opening, end: AsyncStream<Void>.Continuation) {
                    let (gate, end) = AsyncStream<Void>.makeStream()
                    let database = SQLite.Database.Opening { () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database in
                        for await _ in gate {}
                        return try result.get()
                    }
                    return (database, end)
                }

                private static func loaded(_ store: SQLite.Observed.Store<some Sendable>) async {
                    await withCheckedContinuation { loaded in
                        withObservationTracking {
                            _ = store.isLoading
                        } onChange: {
                            loaded.resume()
                        }
                    }
                }

                @Test func `a default that is still opening is read once it is open, and followed`() async throws {
                    let database = try await Note.database("First")
                    let (opening, end) = Self.opening(to: .success(database))
                    let all = withDependencies {
                        $0.defaultDatabase = opening
                    } operation: {
                        SQLite.Observed.All<Note>(wrappedValue: [Note(id: 9, title: "Kept")], scheduling: .immediate)
                    }
                    #expect(all.projectedValue.isLoading)
                    #expect(all.wrappedValue.map(\.title) == ["Kept"])
                    end.finish()
                    await Self.loaded(all.projectedValue)
                    #expect(all.projectedValue.failure == nil)
                    #expect(all.wrappedValue.map(\.title) == ["First"])
                    try await database.write { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                        try Note.insert { Note(id: 1, title: "Second") }.execute(connection)
                    }
                    #expect(all.wrappedValue.map(\.title) == ["First", "Second"])
                }

                @Test func `a default that could not open fails the read with the error of its opening`() async {
                    let (opening, end) = Self.opening(to: .failure(.connection("no store")))
                    let one = withDependencies {
                        $0.defaultDatabase = opening
                    } operation: {
                        SQLite.Observed.One<String?>(Note.select(\.title).limit(1))
                    }
                    #expect(one.projectedValue.failure == nil)
                    end.finish()
                    await Self.loaded(one.projectedValue)
                    #expect(one.projectedValue.failure == .connection("no store"))
                    #expect(one.wrappedValue == nil)
                }

                @Test func `a read cancelled while its default opens stays as the cancel made it`() async throws {
                    let database = try await Note.database("First")
                    let (opening, end) = Self.opening(to: .success(database))
                    let all = withDependencies {
                        $0.defaultDatabase = opening
                    } operation: {
                        SQLite.Observed.All<Note>()
                    }
                    all.projectedValue.cancel()
                    #expect(!all.projectedValue.isLoading)
                    end.finish()
                    _ = try await opening.database
                    try await database.write { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in
                        try Note.insert { Note(id: 1, title: "Second") }.execute(connection)
                    }
                    #expect(all.wrappedValue.isEmpty)
                    #expect(all.projectedValue.failure == nil)
                }

                @Test func `without a default the read fails and reads nothing`() {
                    let all = SQLite.Observed.All<Note>(wrappedValue: [Note(id: 9, title: "Kept")], scheduling: .immediate)
                    let one = SQLite.Observed.One<String?>(Note.select(\.title).limit(1))
                    #expect(all.wrappedValue.map(\.title) == ["Kept"])
                    #expect(all.projectedValue.failure != nil)
                    #expect(one.wrappedValue == nil)
                    guard case .connection(let message) = one.projectedValue.failure else {
                        Issue.record("expected a connection failure, got \(String(describing: one.projectedValue.failure))")
                        return
                    }
                    #expect(message.contains("defaultDatabase"))
                }
            }
        }
    #endif

    #if Observation && Dependencies
        @MainActor
        @Suite(.hang) struct `Unconfigured Tests` {
            @Test func `without a default every form of a fetched list and value fails and keeps its value`() {
                withDependencies {
                    $0.context = .test
                } operation: {
                    let kept = [Note(id: 9, title: "Kept")]
                    let lists = [
                        SQLite.Observed.All<Note>(wrappedValue: kept, Note.all.select(\.self)),
                        SQLite.Observed.All<Note>(wrappedValue: kept, Note.all),
                        SQLite.Observed.All<Note>(wrappedValue: kept, sectionBy: { _ in SQL.Expression<String?>(#""notes"."title""#) }),
                        SQLite.Observed.All<Note>(wrappedValue: kept, Note.all, sectionBy: { _ in SQL.Expression<String?>(#""notes"."title""#) }),
                        SQLite.Observed.All<Note>(wrappedValue: kept, Note.all.select(\.self), sectionBy: { _ in SQL.Expression<String?>(#""notes"."title""#) }),
                    ]
                    for list in lists {
                        #expect(list.wrappedValue == kept)
                        #expect(list.projectedValue.failure != nil)
                    }
                    let one = SQLite.Observed.One<Int>(wrappedValue: 3, Note.all.select { _ in SQL.Expression<Int>("1") }.limit(1))
                    #expect(one.wrappedValue == 3)
                    #expect(one.projectedValue.failure != nil)
                }
            }
        }
    #endif
#endif
