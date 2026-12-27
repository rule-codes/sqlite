#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import ISO_9075_2
    import ISO_9075_3
    import Path
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_Handle_Error
    import SQLite_SQL
    import Testing

    @Table
    struct Word: Equatable {
        let id: Int
        var text: String
        var list: String?
    }

    @Table
    struct Place {
        let id: Int
        var name: String
    }

    struct Answer: SQLite.Request {
        func fetch(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Int { 1 }
    }

    actor Following {
        func observe(_ database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
            Benchmark.consume(try await database.observe { _ throws(ISO.`9075`.`3`.Error) in 1 })
        }

        func follow(_ database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
            Benchmark.consume(try await database.follow(on: self) { _ throws(ISO.`9075`.`3`.Error) in 1 })
        }

        func follow(_ opening: SQLite.Database.Opening) async throws(ISO.`9075`.`3`.Error) {
            Benchmark.consume(try await opening.follow(on: self) { _ throws(ISO.`9075`.`3`.Error) in 1 })
        }

        func next(_ database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
            var answers = try await database.observe { _ throws(ISO.`9075`.`3`.Error) in 1 }.makeAsyncIterator()
            Benchmark.consume(try await answers.next())
        }

        func isolated(_ database: SQLite.Database) async throws(ISO.`9075`.`3`.Error) {
            var answers = try await database.observe { _ throws(ISO.`9075`.`3`.Error) in 1 }.makeAsyncIterator()
            Benchmark.consume(try await answers.next(isolation: self))
        }
    }

    extension Allocations {
        static func counting<Failure: Swift.Error>(_ call: Swift.String, expected: Swift.UInt, _ body: () throws(Failure) -> Swift.Void) {
            Self.record(call, expected: expected) {
                do throws(Failure) { try body() } catch { Issue.record(error) }
            }
        }

        static func awaiting<Failure: Swift.Error>(_ call: Swift.String, expected: Swift.UInt, _ body: () async throws(Failure) -> Swift.Void) {
            Self.record(call, expected: expected) {
                do throws(Failure) { try await body() } catch { Issue.record(error) }
            }
        }

        static func words() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"CREATE TABLE "word" ("id" INTEGER PRIMARY KEY, "text" TEXT NOT NULL, "list" TEXT); INSERT INTO "word" VALUES (1, 'a', NULL)"#)
                try connection.execute(script: #"CREATE TABLE "place" ("id" INTEGER PRIMARY KEY, "name" TEXT NOT NULL); INSERT INTO "place" VALUES (1, 'b')"#)
            }
            return database
        }
    }
#endif
