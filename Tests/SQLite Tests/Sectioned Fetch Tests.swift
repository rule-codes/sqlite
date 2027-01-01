#if SQL
    #if Observation
        import ISO_9075_3
        import SQL
        import SQL_Macros
        import SQLite
        import SQLite_SQL
        import Standard_Library_Extensions_Test_Support
        import Testing

        @Table
        struct Chore {
            let id: Int
            var title = ""
            var list: String?
        }

        func chores() async throws(ISO.`9075`.`3`.Error) -> SQLite.Database {
            let database = try Scratch.database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "chore" ("id" INTEGER PRIMARY KEY, "title" TEXT NOT NULL, "list" TEXT)"#).execute(connection)
                try #sql(#"INSERT INTO "chore" VALUES (1, 'Milk', 'Home'), (2, 'Report', 'Work'), (3, 'Bread', 'Home'), (4, 'Idea', NULL)"#).execute(connection)
            }
            return database
        }

        @MainActor
        @Suite(.hang) struct `Sectioned Tests` {
            @Test func `rows are grouped under their section, in section order, the unnamed one last`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(sectionBy: { $0.list }, database: database) var all: [Chore]
                #expect(_all.sections.names == ["Home", "Work", nil])
                #expect(_all.sections[sectionName: "Home"].map { $0.map(\.title) } == ["Milk", "Bread"])
                #expect(all.count == 4)
            }

            @Test func `an unsectioned fetch is one unnamed section`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(Chore.order(by: \.id), database: database) var all: [Chore]
                #expect(_all.sections.names == [nil])
                #expect(all.map(\.title) == ["Milk", "Report", "Bread", "Idea"])
            }

            @Test func `a statement can be sectioned by an ordering term`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(Chore.select(\.title), sectionBy: { $0.list.desc() }, database: database) var titles: [String]
                #expect(_titles.sections.names == [nil, "Work", "Home"])
            }

            @Test func `a table sectioned in descending order lists the sections in reverse, the unnamed one first`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(sectionBy: { $0.list.desc() }, database: database) var all: [Chore]
                #expect(_all.sections.names == [nil, "Work", "Home"])
                #expect(_all.sections[sectionName: "Home"].map { $0.map(\.title) } == ["Milk", "Bread"])
            }

            @Test func `rows with no section name share the nil section`() async throws {
                let database = try await chores()
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"INSERT INTO "chore" VALUES (5, 'Call', NULL)"#).execute(connection)
                }
                @SQLite.Observed.All(sectionBy: { $0.list }, database: database) var all: [Chore]
                #expect(_all.sections.names == ["Home", "Work", nil])
                #expect(Set(_all.sections[sectionName: nil].map { $0.map(\.title) } ?? []) == ["Idea", "Call"])
            }

            @Test func `an empty result has no sections`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(Chore.where { $0.id > 100 }, sectionBy: { $0.list }, database: database) var all: [Chore]
                #expect(_all.sections.names.isEmpty)
                #expect(all.isEmpty)
            }

            @Test func `a statement with a filter keeps only the matching rows in their sections`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(Chore.where { $0.id > 1 }, sectionBy: { $0.list }, database: database) var all: [Chore]
                #expect(_all.sections.names == ["Home", "Work", nil])
                #expect(_all.sections[sectionName: "Home"].map { $0.map(\.title) } == ["Bread"])
            }

            @Test func `a change that adds a section is delivered`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(sectionBy: { $0.list }, database: database) var all: [Chore]
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"INSERT INTO "chore" VALUES (5, 'Run', 'Health')"#).execute(connection)
                }
                #expect(_all.sections.names == ["Health", "Home", "Work", nil])
                #expect(all.count == 5)
            }

            @Test func `a change that removes the last row of a section is delivered`() async throws {
                let database = try await chores()
                @SQLite.Observed.All(sectionBy: { $0.list }, database: database) var all: [Chore]
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"DELETE FROM "chore" WHERE "list" = 'Work'"#).execute(connection)
                }
                #expect(_all.sections.names == ["Home", nil])
            }

            @Test func `loading again with another sectioning replaces the sections`() async throws {
                let database = try await chores()
                let store = SQLite.Observed.Store(value: [Chore].Sections<String?>())
                try await store.load(Chore.all.select(), sectionBy: SQL.Sectioning<String?>(Chore.columns.list), database: database)
                #expect(store.value.names == ["Home", "Work", nil])
                try await store.load(Chore.all.select(), sectionBy: SQL.Sectioning<String?>(Chore.columns.list.desc()), database: database)
                #expect(store.value.names == [nil, "Work", "Home"])
            }
        }
    #endif

    #if Observation
        extension `Sectioned Tests` {
            @Test func `a connection fetches the sections of a statement`() async throws {
                let database = try await chores()
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql(#"CREATE TABLE "place" ("name" TEXT NOT NULL)"#).execute(connection)
                    try #sql(#"INSERT INTO "place" VALUES ('Home')"#).execute(connection)
                }
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    let list: KeyPath<Chore.Definition, SQL.Columns.Stored<Chore, String?>> = \.list
                    let byPath = try Chore.order(by: \.id).select(\.title).sections(connection, by: list)
                    #expect(byPath.names == ["Home", "Work", nil])
                    let joined = try Chore.join(Place.all) { $0.list.eq($1.name) }
                        .select { chore, _ in chore.title }
                        .sections(connection, by: { chore, _ in chore.list })
                    #expect(joined.names == ["Home"])
                }
            }
        }

        @Table
        struct Place {
            let name: String
        }
    #endif
#endif
