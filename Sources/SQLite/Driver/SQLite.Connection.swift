public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQLite {
    @frozen public struct Connection: ISO.`9075`.Connection, ~Copyable, ~Escapable {
        let core: Core

        @_lifetime(borrow core)
        init(_ core: borrowing Core) {
            self.core = copy core
        }
    }
}

extension SQLite.Connection {
    public var dialect: SQLite { SQLite() }

    public func execute(_ statement: ISO.`9075`.Rendering) throws(ISO.`9075`.Error) -> Cardinal {
        try core.step(statement) { _ in }
        return Cardinal(UInt(core.changes))
    }

    // swift-linter:disable:next compound identifier
    // REASON: the name of `ISO.9075.Connection.fetchAll(_:decode:)`, the requirement this witnesses.
    public func fetchAll<Value>(
        _ statement: ISO.`9075`.Rendering,
        decode: (SQLite.Connection.Row) throws(ISO.`9075`.Error) -> Value
    ) throws(ISO.`9075`.Error) -> [Value] {
        var values: [Value] = []
        try core.step(statement) { row throws(ISO.`9075`.Error) in values.append(try decode(row)) }
        return values
    }

    // swift-linter:disable:next compound identifier
    // REASON: the name of `ISO.9075.Connection.fetchOne(_:decode:)`, the requirement this witnesses.
    public func fetchOne<Value>(
        _ statement: ISO.`9075`.Rendering,
        decode: (SQLite.Connection.Row) throws(ISO.`9075`.Error) -> Value
    ) throws(ISO.`9075`.Error) -> Value? {
        var value: Value?
        try core.step(statement, first: true) { row throws(ISO.`9075`.Error) in value = try decode(row) }
        return value
    }
}

@available(*, unavailable)
extension SQLite.Connection: Sendable {}

extension SQLite.Connection {
    public var isInsideTransaction: Bool { core.isInsideTransaction }

    public func savepoint<Thrown: Swift.Error>(
        _ body: () throws(Thrown) -> Completion
    ) throws(ISO.`9075`.Failure<Thrown>) {
        try scope(
            opening: "SAVEPOINT sqlite_scope",
            keeping: "RELEASE SAVEPOINT sqlite_scope",
            undoing: "ROLLBACK TRANSACTION TO SAVEPOINT sqlite_scope; RELEASE SAVEPOINT sqlite_scope",
            body
        )
    }

    public func transaction<Thrown: Swift.Error>(
        _ body: () throws(Thrown) -> Completion
    ) throws(ISO.`9075`.Failure<Thrown>) {
        try scope(opening: "BEGIN IMMEDIATE TRANSACTION", keeping: "COMMIT TRANSACTION", undoing: "ROLLBACK TRANSACTION", body)
    }

    @_disfavoredOverload
    // swift-linter:disable:next untyped throws
    // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    public func savepoint(_ body: () throws -> Completion) throws {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            try scope(
                opening: "SAVEPOINT sqlite_scope",
                keeping: "RELEASE SAVEPOINT sqlite_scope",
                undoing: "ROLLBACK TRANSACTION TO SAVEPOINT sqlite_scope; RELEASE SAVEPOINT sqlite_scope",
                body
            )
        } catch {
            throw error.thrown
        }
    }

    @_disfavoredOverload
    // swift-linter:disable:next untyped throws
    // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    public func transaction(_ body: () throws -> Completion) throws {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            try scope(opening: "BEGIN IMMEDIATE TRANSACTION", keeping: "COMMIT TRANSACTION", undoing: "ROLLBACK TRANSACTION", body)
        } catch {
            throw error.thrown
        }
    }

    private func scope<Thrown: Swift.Error>(
        opening: String,
        keeping: String,
        undoing: String,
        _ body: () throws(Thrown) -> Completion
    ) throws(ISO.`9075`.Failure<Thrown>) {
        do throws(SQLite.Error) {
            try core.control(opening)
        } catch {
            throw .database(ISO.`9075`.Error(error))
        }
        let completion: Completion
        do throws(Thrown) {
            completion = try body()
        } catch {
            if core.isInsideTransaction {
                do throws(SQLite.Error) { try core.control(undoing) } catch {}
            }
            throw .body(error)
        }
        do throws(SQLite.Error) {
            switch completion {
            case .commit: try core.control(keeping)
            case .rollback: try core.control(undoing)
            }
        } catch {
            if core.isInsideTransaction {
                do throws(SQLite.Error) { try core.control(undoing) } catch {}
            }
            throw .database(ISO.`9075`.Error(error))
        }
    }
}

extension SQLite.Connection {
    public func execute(script: String) throws(ISO.`9075`.Error) {
        do throws(SQLite.Error) {
            try core.run(script: script)
        } catch {
            throw ISO.`9075`.Error(error)
        }
    }
}

extension SQL.Fetching where Base: SQL::SQL.Statement & Copyable {
    public func rows(_ connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> [SQLite.Row] {
        try connection.fetchAll(base.query) { row in SQLite.Row(row) }
    }
}

extension SQLite.Connection {
    public borrowing func seed(@SQL.Seeds.Builder _ build: () -> [SQL.Seed]) throws(ISO.`9075`.Error) {
        for insert in SQL.Seeds(build) {
            try insert.execute(self)
        }
    }
}
