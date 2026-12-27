#if SQL
    #if Observation && Dependencies
        import Dependency
        import ISO_9075_3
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

                @Test func `every form of a fetched list and value reads the default database`() async throws {
                    let database = try await Note.database("First", "Second")
                    withDependencies {
                        $0.defaultDatabase = database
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

    #if Observation && Dependencies
        @MainActor
        @Suite(.timeLimit(.minutes(5))) struct `Unconfigured Tests` {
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
