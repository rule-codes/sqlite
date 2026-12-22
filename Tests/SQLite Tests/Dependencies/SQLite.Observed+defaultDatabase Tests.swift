#if Observation && Dependencies
    import Dependency
    import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_Dependency
    import SQLite_SQL
    import Testing

    @Table("notes")
    private struct Note: Equatable {
        let id: Int
        var title = ""
    }

    extension Note {
        static func database(_ titles: String...) async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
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
        @Suite(.timeLimit(.minutes(1))) struct `Default Database` {
            @Test func `the forms without database read the default database`() async throws {
                let database = try await Note.database("Default")
                withDependencies {
                    $0.defaultDatabase = database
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
                    $0.defaultDatabase = database
                } operation: {
                    let all = SQLite.Observed.All<Note>()
                    #expect(all.projectedValue.failure == nil)
                    #expect(all.wrappedValue.map(\.title) == ["First", "Second"])
                }
            }

            @Test func `an explicit database wins over the default`() async throws {
                let ambient = try await Note.database("Default")
                let explicit = try await Note.database("Explicit")
                withDependencies {
                    $0.defaultDatabase = ambient
                } operation: {
                    let all = SQLite.Observed.All<Note>(database: explicit)
                    #expect(all.wrappedValue.map(\.title) == ["Explicit"])
                }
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
