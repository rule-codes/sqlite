#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    private struct Account {
        let id: Int
        var name: String
    }

    @Table
    private struct Member {
        let id: Int
        var name: String
        var email: String
    }

    @Suite struct `SQLite.Conflict Tests` {
        private struct Outcome: Equatable {
            var refused: Bool
            var open: Bool
            var rows: [String]
        }

        private static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "account" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL UNIQUE DEFAULT 'new')"#)
                    .execute(connection)
                try #sql(#"INSERT INTO "account" VALUES (1, 'ada'), (2, 'bo')"#).execute(connection)
            }
            return database
        }

        private static func outcome(of statement: sending some SQL.Statement<()>) async throws -> Outcome {
            let database = try await database()
            return try await database.write(transaction: .omitted) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: "BEGIN")
                try Account.insert { Account(id: 3, name: "cy") }.execute(connection)
                var refused = false
                do throws(ISO.`9075`.`3`.Error) {
                    try statement.execute(connection)
                } catch {
                    refused = true
                }
                let open = connection.isInsideTransaction
                if open { try connection.execute(script: "COMMIT") }
                let rows = try Account.all.order(by: \.id).fetch.all(connection).map { "\($0.id) \($0.name)" }
                return Outcome(refused: refused, open: open, rows: rows)
            }
        }

        private static func insert(or conflict: SQLite.Conflict) -> SQL.InsertOf<Account> {
            Account.insert {
                Account(id: 4, name: "di")
                Account(id: 5, name: "ada")
                Account(id: 6, name: "ed")
            }
            .or(conflict)
        }

        @Test func `abort undoes the statement and keeps the transaction`() async throws {
            let outcome = try await Self.outcome(of: Self.insert(or: .abort))
            #expect(outcome == Outcome(refused: true, open: true, rows: ["1 ada", "2 bo", "3 cy"]))
        }

        @Test func `fail keeps the rows before the one that broke a constraint`() async throws {
            let outcome = try await Self.outcome(of: Self.insert(or: .fail))
            #expect(outcome == Outcome(refused: true, open: true, rows: ["1 ada", "2 bo", "3 cy", "4 di"]))
        }

        @Test func `ignore leaves the row out and goes on`() async throws {
            let outcome = try await Self.outcome(of: Self.insert(or: .ignore))
            #expect(outcome == Outcome(refused: false, open: true, rows: ["1 ada", "2 bo", "3 cy", "4 di", "6 ed"]))
        }

        @Test func `replace deletes the row in the way`() async throws {
            let outcome = try await Self.outcome(of: Self.insert(or: .replace))
            #expect(outcome == Outcome(refused: false, open: true, rows: ["2 bo", "3 cy", "4 di", "5 ada", "6 ed"]))
        }

        @Test func `rollback ends the transaction and undoes all it wrote`() async throws {
            let outcome = try await Self.outcome(of: Self.insert(or: .rollback))
            #expect(outcome == Outcome(refused: true, open: false, rows: ["1 ada", "2 bo"]))
        }

        private static func copy(or conflict: SQLite.Conflict) -> SQL.InsertOf<Account> {
            Account.insert {
                ($0.id, $0.name)
            } select: {
                Account.all.select { ($0.id + 10, $0.name) }
            }
            .or(conflict)
        }

        @Test func `an insert from a select takes the clause`() async throws {
            let ignored = try await Self.outcome(of: Self.copy(or: .ignore))
            #expect(ignored == Outcome(refused: false, open: true, rows: ["1 ada", "2 bo", "3 cy"]))
            let replaced = try await Self.outcome(of: Self.copy(or: .replace))
            #expect(replaced == Outcome(refused: false, open: true, rows: ["11 ada", "12 bo", "13 cy"]))
        }

        @Test func `an insert of default values takes the clause`() async throws {
            let database = try await Self.database()
            let (kept, replaced) = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Account.insert().execute(connection)
                try Account.insert().or(.ignore).execute(connection)
                let kept = try Account.all.order(by: \.id).select(\.id).fetch.all(connection)
                try Account.insert().or(.replace).execute(connection)
                return (kept, try Account.all.order(by: \.id).select(\.id).fetch.all(connection))
            }
            #expect(kept == [1, 2, 3])
            #expect(replaced == [1, 2, 4])
        }

        @Test func `an update takes each of the five`() async throws {
            let expected: [(SQLite.Conflict, Outcome)] = [
                (.abort, Outcome(refused: true, open: true, rows: ["1 ada", "2 bo", "3 cy"])),
                (.fail, Outcome(refused: true, open: true, rows: ["1 x", "2 bo", "3 cy"])),
                (.ignore, Outcome(refused: false, open: true, rows: ["1 x", "2 bo", "3 z"])),
                (.replace, Outcome(refused: false, open: true, rows: ["2 x", "3 z"])),
                (.rollback, Outcome(refused: true, open: false, rows: ["1 ada", "2 bo"])),
            ]
            for (conflict, outcome) in expected {
                let update = Account.update { $0.name = #sql(#"CASE "id" WHEN 3 THEN 'z' ELSE 'x' END"#) }
                let found = try await Self.outcome(of: update.or(conflict))
                #expect(found == outcome, "\(conflict)")
            }
        }

        private static func members() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "member" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL, "email" TEXT NOT NULL UNIQUE)"#)
                    .execute(connection)
                try #sql(#"INSERT INTO "member" VALUES (1, 'ada', 'a@x'), (2, 'bo', 'b@x')"#).execute(connection)
            }
            return database
        }

        private static func upsert(or conflict: SQLite.Conflict) -> SQL.InsertOf<Member> {
            Member.insert {
                Member(id: 1, name: "al", email: "a@x")
                Member(id: 3, name: "cy", email: "b@x")
            } existing: {
                $0.id
            } doUpdate: { row, excluded in
                row.name = excluded.name
            }
            .or(conflict)
        }

        @Test func `ON CONFLICT answers for its own constraint and the clause for the others`() async throws {
            for (conflict, expected) in [(SQLite.Conflict.ignore, ["1 al", "2 bo"]), (.replace, ["1 al", "3 cy"])] {
                let database = try await Self.members()
                let rows = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try Self.upsert(or: conflict).execute(connection)
                    return try Member.all.order(by: \.id).fetch.all(connection).map { "\($0.id) \($0.name)" }
                }
                #expect(rows == expected, "\(conflict)")
            }
        }

        @Test func `the update of DO UPDATE aborts whatever the clause says`() async throws {
            let database = try await Self.members()
            await #expect(throws: (any Swift.Error).self) {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try Member.insert {
                        Member(id: 1, name: "al", email: "a@x")
                    } existing: {
                        $0.id
                    } doUpdate: { row, _ in
                        row.email = "b@x"
                    }
                    .or(.ignore)
                    .execute(connection)
                }
            }
        }
    }
#endif
