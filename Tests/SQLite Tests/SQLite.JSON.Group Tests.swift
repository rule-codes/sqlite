#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    struct Pet: Codable, Equatable {
        let id: Int
        var name: String
    }

    @Suite struct `SQLite.JSON.Group Tests` {
        private static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "pet" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "pet" VALUES (1, 'b'), (2, 'a'), (3, 'a')"#).execute(connection)
                try #sql(#"CREATE TABLE "doc" ("id" INTEGER PRIMARY KEY, "body" TEXT)"#).execute(connection)
                try #sql(#"INSERT INTO "doc" VALUES (1, '{"author":"b","stars":1}'), (2, '{"author":"a","stars":2}')"#)
                    .execute(connection)
            }
            return database
        }

        private static func grouped(_ aggregate: some SQL.Query.Expression, from table: String) async throws -> String? {
            try await grouped(of: aggregate.fragment, from: table)
        }

        private static func grouped(of fragment: ISO.`9075`.`2`.Fragment, from table: String) async throws -> String? {
            let database = try await Self.database()
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT json(\(fragment)) FROM \(quote: table)", as: String?.self)
                    .fetch.one(connection).flatMap(\.self)
            }
        }

        @Test func `a column is gathered into one array`() async throws {
            let name: SQL.Expression<String> = SQL.Expression(#""name""#)
            let ordered = name.json(group: .removed, order: name)
            #expect(try await Self.grouped(ordered, from: "pet") == #"["a","b"]"#)
            #expect(try await Self.grouped(name.jsonb(group: .removed, order: name), from: "pet") == #"["a","b"]"#)
            #expect(try await Self.grouped(name.json(group: .kept, filter: name.eq("a")), from: "pet") == #"["a","a"]"#)
            #expect(try await Self.grouped(name.jsonb(group: .kept, filter: name.eq("a")), from: "pet") == #"["a","a"]"#)
        }

        @Test func `documents are gathered into one array, also optional ones`() async throws {
            let body: SQL.Expression<SQLite.JSON.Representation<Meta>> = SQL.Expression(#""body""#)
            let blob: SQL.Expression<SQLite.JSONB.Representation<Meta>> = SQL.Expression(#""body""#)
            let optional: SQL.Expression<SQLite.JSON.Representation<Meta>?> = SQL.Expression(#""body""#)
            let optionalBlob: SQL.Expression<SQLite.JSONB.Representation<Meta>?> = SQL.Expression(#""body""#)
            let id: SQL.Expression<Int> = SQL.Expression(#""id""#)
            let both = #"[{"author":"b","stars":1},{"author":"a","stars":2}]"#
            let reversed = #"[{"author":"a","stars":2},{"author":"b","stars":1}]"#
            let first = #"[{"author":"b","stars":1}]"#
            #expect(try await Self.grouped(body.json(group: .kept), from: "doc") == both)
            #expect(try await Self.grouped(body.json(group: .kept, order: id.desc()), from: "doc") == reversed)
            #expect(try await Self.grouped(blob.jsonb(group: .kept, filter: id.eq(1)), from: "doc") == first)
            #expect(try await Self.grouped(blob.jsonb(group: .kept, order: id.desc()), from: "doc") == reversed)
            #expect(try await Self.grouped(optional.json(group: .kept), from: "doc") == both)
            #expect(try await Self.grouped(optional.json(group: .kept, order: id.desc()), from: "doc") == reversed)
            #expect(try await Self.grouped(optionalBlob.jsonb(group: .kept, filter: id.eq(1)), from: "doc") == first)
            #expect(try await Self.grouped(optionalBlob.jsonb(group: .kept, order: id.desc()), from: "doc") == reversed)
        }

        @Test func `a row is gathered as an object of its columns`() async throws {
            let one = #"{"id":1,"name":"b"}"#
            #expect(try await Self.grouped(Pet.columns.json, from: "pet") == one)
            #expect(try await Self.grouped(Pet.columns.jsonb, from: "pet") == one)
            let all = #"[{"id":1,"name":"b"},{"id":2,"name":"a"},{"id":3,"name":"a"}]"#
            let reversed = #"[{"id":3,"name":"a"},{"id":2,"name":"a"},{"id":1,"name":"b"}]"#
            let id = Pet.columns.id
            #expect(try await Self.grouped(Pet.columns.json(group: .kept), from: "pet") == all)
            #expect(try await Self.grouped(Pet.columns.jsonb(group: .kept), from: "pet") == all)
            #expect(try await Self.grouped(Pet.columns.json(group: .kept, order: id.desc()), from: "pet") == reversed)
            #expect(try await Self.grouped(Pet.columns.jsonb(group: .kept, order: id.desc()), from: "pet") == reversed)
        }

        @Test func `a row that a join did not find is left out of the group`() async throws {
            let found = #"[{"id":1,"name":"b"},{"id":2,"name":"a"},{"id":3,"name":"a"}]"#
            let second = #"[{"id":2,"name":"a"}]"#
            let id = Pet.columns.id
            #expect(try await Self.grouped(Pet?.columns.json(group: .kept), from: "pet") == found)
            #expect(try await Self.grouped(Pet?.columns.jsonb(group: .kept), from: "pet") == found)
            let reversed = #"[{"id":3,"name":"a"},{"id":2,"name":"a"},{"id":1,"name":"b"}]"#
            #expect(try await Self.grouped(Pet?.columns.json(group: .kept, order: id.desc()), from: "pet") == reversed)
            #expect(try await Self.grouped(Pet?.columns.jsonb(group: .kept, order: id.desc()), from: "pet") == reversed)
            #expect(try await Self.grouped(Pet?.columns.json(group: .kept, order: id, filter: id.eq(2)), from: "pet") == second)
            #expect(try await Self.grouped(Pet?.columns.jsonb(group: .kept, order: id, filter: id.eq(2)), from: "pet") == second)
            #expect(try await Self.grouped(Pet?.columns.json(group: .kept, filter: id.eq(2)), from: "pet") == second)
            #expect(try await Self.grouped(Pet?.columns.jsonb(group: .kept, filter: id.eq(2)), from: "pet") == second)
        }
    }
#endif
