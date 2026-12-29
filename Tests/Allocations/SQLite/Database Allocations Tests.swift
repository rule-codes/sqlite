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

    extension Allocations {
        @Test(.timeLimit(.minutes(1)))
        func `a database is opened and closed`() async throws {
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            let path = try Path::Path(validating: folder.appending(path: "store.sqlite").path)
            let optional: Path::Path? = path
            Self.counting("SQLite.Database.init(path: Path::Path, configuration: SQLite.Configuration)", expected: 309) { Benchmark.consume(try SQLite.Database(path: path)) }
            Self.counting("SQLite.Database.init(path: Path::Path?, configuration: SQLite.Configuration)", expected: 309) { Benchmark.consume(try SQLite.Database(path: optional)) }
            Self.counting("SQLite.Database.close()", expected: 143) { try SQLite.Database().close() }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a database reads and writes`() async throws {
            let database = try await Self.words()
            Self.counting("SQLite.Database.read(_: (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> sending Value)", expected: 0) {
                Benchmark.consume(try database.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 })
            }
            Self.awaiting("SQLite.Database.write(transaction:_:)", expected: 2) {
                Benchmark.consume(try await database.write(transaction: .opened) { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 })
            }
            Self.awaiting("SQLite.Database.alter(_:)", expected: 8) { Benchmark.consume(try await database.alter { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 }) }
            Self.awaiting("SQLite.Database.schema()", expected: 62) { Benchmark.consume(try await database.schema()) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a database is copied into a new file`() async throws {
            let database = try await Self.words()
            let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).path
            let copy = try Path::Path(validating: file)
            Self.awaiting("SQLite.Database.vacuum(into:)", expected: 196) {
                try await database.vacuum(into: copy)
                _ = unlink(file)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a database already open is reached through its opening`() async throws {
            let opening = SQLite.Database.Opening(try await Self.words())
            Self.counting("SQLite.Database.Opening.read(_: (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> sending Value)", expected: 0) {
                Benchmark.consume(try opening.read { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 })
            }
            Self.awaiting("SQLite.Database.Opening.database", expected: 1) { Benchmark.consume(try await opening.database) }
            Self.awaiting("SQLite.Database.Opening.write(transaction:_:)", expected: 3) {
                Benchmark.consume(try await opening.write(transaction: .opened) { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 })
            }
            Self.awaiting("SQLite.Database.Opening.alter(_:)", expected: 9) { Benchmark.consume(try await opening.alter { (_: borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) in 1 }) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a database tells what it commits`() async throws {
            let database = try await Self.words()
            let opening = SQLite.Database.Opening { () throws(ISO.`9075`.`3`.Error) in database }
            Self.record("SQLite.Database.observe(statements:)", expected: 3) { Benchmark.consume(database.observe(statements: { _ in })) }
            Self.record("SQLite.Database.changes(to:)", expected: 8) { Benchmark.consume(database.changes(to: ["word"])) }
            Self.record("SQLite.Database.commits(to:)", expected: 24) { Benchmark.consume(database.commits(to: ["word"])) }
            Self.record("SQLite.Database.Opening.init(_: SQLite.Database)", expected: 0) { Benchmark.consume(SQLite.Database.Opening(database)) }
            Self.record("SQLite.Database.Opening.init(_: () async throws(ISO.`9075`.`3`.Error) -> SQLite.Database)", expected: 18) {
                Benchmark.consume(SQLite.Database.Opening { () throws(ISO.`9075`.`3`.Error) in database })
            }
            Self.record("SQLite.Database.Opening.commits(to:)", expected: 32) { Benchmark.consume(opening.commits(to: ["word"])) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a read is followed`() async throws {
            let database = try await Self.words()
            let opening = SQLite.Database.Opening { () throws(ISO.`9075`.`3`.Error) in database }
            let listener = Following()
            Self.awaiting("SQLite.Database.follow(on:_:)", expected: 8) { try await listener.follow(database) }
            Self.awaiting("SQLite.Database.Opening.follow(on:_:)", expected: 8) { try await listener.follow(opening) }
            Self.awaiting("SQLite.Database.observe(isolation:_:)", expected: 6) { try await listener.observe(database) }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a followed read gives its first answer`() async throws {
            let database = try await Self.words()
            let listener = Following()
            Self.awaiting("SQLite.Follow.Read.Iterator.next()", expected: 8) { try await listener.next(database) }
            Self.awaiting("SQLite.Follow.Read.Iterator.next(isolation:)", expected: 8) { try await listener.isolated(database) }
        }

        @MainActor
        @Test(.timeLimit(.minutes(1)))
        func `a followed read is iterated`() async throws {
            let database = try await Self.words()
            let read = try await database.observe { _ throws(ISO.`9075`.`3`.Error) in 1 }
            Self.record("SQLite.Follow.Read.makeAsyncIterator()", expected: 0) { Benchmark.consume(read.makeAsyncIterator()) }
        }
    }
#endif
