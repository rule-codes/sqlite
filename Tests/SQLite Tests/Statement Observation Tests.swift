#if SQL
    import Cardinal
    import ISO_9075_3
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_Test_Support
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    private final class Seen: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        private let all = Mutex<[SQL.Observation]>([])

        func add(_ observation: SQL.Observation) { all.withLock { $0.append(observation) } }

        func rows(of fragment: String) -> [Cardinal] {
            all.withLock { $0.filter { $0.statement.contains(fragment) }.map(\.rows) }
        }
    }

    @Suite(.hang) struct `Observer Tests` {
        @Suite struct Integration {}
    }

    extension `Observer Tests`.Integration {
        @Test func `an observer in the configuration gets the text and the rows of each statement`() async throws {
            let seen = Seen()
            var configuration = SQLite.Configuration()
            configuration.observer = { seen.add($0) }
            let database = try SQLite.Database(configuration: configuration)
            defer { database.close() }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE entry (id INTEGER PRIMARY KEY, owner INTEGER)")
                for owner in 0..<3 { try connection.execute(sql: "INSERT INTO entry (owner) VALUES (?)", arguments: owner) }
            }
            let found = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Int.rows(connection, sql: "SELECT id FROM entry WHERE owner = 1")
            }
            #expect(found.count == 1)
            #expect(seen.rows(of: "SELECT id FROM entry") == [1])
            #expect(seen.rows(of: "INSERT INTO entry") == [1, 1, 1])
        }

        @Test func `a read by owner returns no more rows when rows of other owners are added`() async throws {
            let seen = Seen()
            var configuration = SQLite.Configuration()
            configuration.observer = { seen.add($0) }
            let database = try SQLite.Database(configuration: configuration)
            defer { database.close() }
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(sql: "CREATE TABLE entry (id INTEGER PRIMARY KEY, owner INTEGER)")
                try connection.execute(sql: "CREATE INDEX entry_owner ON entry (owner)")
                for _ in 0..<5 { try connection.execute(sql: "INSERT INTO entry (owner) VALUES (1)") }
            }
            let read = { () async throws in
                _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try Int.rows(connection, sql: "SELECT id FROM entry WHERE owner = 1 ORDER BY id")
                }
            }
            try await read()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                for _ in 0..<200 { try connection.execute(sql: "INSERT INTO entry (owner) VALUES (2)") }
            }
            try await read()
            let rows = seen.rows(of: "SELECT id FROM entry")
            #expect(rows == [5, 5])
        }
    }
#endif
