public import ISO_9075_Call_Level_Interface
public import ISO_9075_Information_Schema
public import Path
public import SQL
public import SQLite_SQL
internal import SQLite_Shims

extension SQLite {
    // UNFROZEN: its workers and connection slots are still being designed.
    public struct Database: ISO.`9075`.Database, Sendable {
        let writer: SQLite.Worker

        let readers: SQLite.Readers?

        let direct: SQLite.Connection.Slot

        let holder: SQLite.Connection.Slot?

        let checkpointer: SQLite.Worker?

        let hub: SQLite.Hub

        let observers: SQL.Observation.Observers

        let observing: SQL.Observation.Subscription?

        public let path: Path::Path?

        public init(configuration: SQLite.Configuration = SQLite.Configuration()) throws(SQLite.Error) {
            let observers = SQL.Observation.Observers()
            var configuration = configuration
            configuration.observers = observers
            let slot = try SQLite.Connection.Slot(
                path: ":memory:",
                flags: SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE,
                journal: .asFound,
                configuration: configuration
            )
            self.writer = SQLite.Worker(slot: slot)
            self.checkpointer = nil
            self.readers = nil
            self.direct = slot
            self.holder = nil
            self.hub = SQLite.Hub()
            self.observers = observers
            self.observing = configuration.observer.map { observers.observe($0) }
            slot.follow(hub)
            self.path = nil
        }

        public init(
            path: Path::Path?,
            configuration: SQLite.Configuration = SQLite.Configuration()
        ) throws(SQLite.Error) {
            if let path {
                try self.init(path: path, configuration: configuration)
            } else {
                try self.init(configuration: configuration)
            }
        }

        public init(
            path file: Path::Path,
            configuration: SQLite.Configuration = SQLite.Configuration()
        ) throws(SQLite.Error) {
            let path = file
            guard path.string != ":memory:" else {
                self = try Self(configuration: configuration)
                return
            }
            let observers = SQL.Observation.Observers()
            var configuration = configuration
            configuration.observers = observers
            var holder: SQLite.Connection.Slot?
            if configuration.readonly {
                _ = try SQLite.Readers.slot(path: path, configuration: SQLite.Configuration())
                var holding = SQLite.Configuration()
                holding.busyTimeout = configuration.busyTimeout
                do throws(SQLite.Error) {
                    holder = try SQLite.Connection.Slot(
                        path: path,
                        flags: SQLITE_OPEN_READWRITE,
                        journal: .asFound,
                        configuration: holding
                    )
                } catch {}
                do {
                    try holder?.run(.read) { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) in
                        _ = try connection.fetchAll("SELECT 1 FROM sqlite_master LIMIT 1") { _ in () }
                    }
                } catch {}
            }
            let writer = try SQLite.Connection.Slot(
                path: path,
                flags: configuration.readonly ? SQLITE_OPEN_READONLY : SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE,
                journal: configuration.readonly ? .asFound : .writeAheadLog,
                configuration: configuration
            )
            var checkpointer: SQLite.Worker?
            if case .concurrent = configuration.checkpoint, !configuration.readonly {
                var plain = SQLite.Configuration()
                plain.busyTimeout = configuration.busyTimeout
                let slot = try SQLite.Connection.Slot(
                    path: path,
                    flags: SQLITE_OPEN_READWRITE,
                    journal: .writeAheadLog,
                    configuration: plain
                )
                checkpointer = SQLite.Worker(slot: slot)
            }
            self.checkpointer = checkpointer
            self.writer = SQLite.Worker(slot: writer, checkpointer: checkpointer)
            self.readers = SQLite.Readers(path: path, configuration: configuration)
            self.direct = try SQLite.Readers.slot(path: path, configuration: configuration)
            self.holder = holder
            self.hub = SQLite.Hub()
            self.observers = observers
            self.observing = configuration.observer.map { observers.observe($0) }
            writer.follow(hub)
            self.path = file
        }
    }
}

extension SQLite.Database: SQL.Observation.Database {
    public func observe(statements observer: @escaping @Sendable (SQL.Observation) -> Void) -> SQL.Observation.Subscription {
        observers.observe(observer)
    }
}

extension SQLite.Database {
    public typealias Connection = SQLite.Connection

    @_disfavoredOverload
    nonisolated(nonsending) public func read<Value, Thrown: Swift.Error>(
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try await reading(body)
    }

    nonisolated(nonsending) public func read<Value>(
        _ body: sending (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> sending Value
    ) async throws(ISO.`9075`.Error) -> sending Value {
        do throws(ISO.`9075`.Failure<ISO.`9075`.Error>) {
            return try await reading(body)
        } catch {
            throw error.error
        }
    }

    nonisolated(nonsending) func reading<Value, Thrown: Swift.Error>(
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        guard let readers else { return try await writer.run(.guardedRead, body) }
        let lease: SQLite.Readers.Lease
        do throws(SQLite.Error) {
            lease = try readers.lease()
        } catch {
            throw .database(ISO.`9075`.Error(error))
        }
        defer { readers.release(lease) }
        return try await lease.worker.run(.read, body)
    }

    @_disfavoredOverload
    nonisolated(nonsending) public func write<Value, Thrown: Swift.Error>(
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try await publishing(.write, body)
    }

    @_disfavoredOverload
    // swift-linter:disable:next compound identifier
    // REASON: the name of `ISO.9075.Database.withRollback(_:)`, the requirement of the call-level interface, and of its overloads.
    nonisolated(nonsending) public func withRollback<Value, Thrown: Swift.Error>(
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try await writer.run(.rollback, body)
    }
}

extension SQLite.Database {
    nonisolated(nonsending) func publishing<Value, Thrown: Swift.Error>(
        _ scope: SQLite.Connection.Slot.Scope,
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        let receipt = SQLite.Hub.Receipt(hub: hub)
        let value = try await writer.run(scope, publishing: receipt, body)
        await hub.settle(receipt)
        return value
    }
}

extension SQLite.Database {
    // swift-format-ignore
    @_disfavoredOverload
    nonisolated(nonsending) public func read<Value>(
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
        _ body: sending (borrowing SQLite.Connection) throws -> sending Value
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    ) async throws -> sending Value {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            return try await reading(body)
        } catch {
            throw error.thrown
        }
    }

    // swift-format-ignore
    @_disfavoredOverload
    nonisolated(nonsending) public func write<Value>(
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
        _ body: sending (borrowing SQLite.Connection) throws -> sending Value
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    ) async throws -> sending Value {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            return try await publishing(.write, body)
        } catch {
            throw error.thrown
        }
    }

    // swift-format-ignore
    @_disfavoredOverload
    // swift-linter:disable:next compound identifier
    // REASON: the name of `ISO.9075.Database.withRollback(_:)`, the requirement of the call-level interface, and of its overloads.
    nonisolated(nonsending) public func withRollback<Value>(
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
        _ body: sending (borrowing SQLite.Connection) throws -> sending Value
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    ) async throws -> sending Value {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            return try await writer.run(.rollback, body)
        } catch {
            throw error.thrown
        }
    }

    // swift-format-ignore
    @_disfavoredOverload
    nonisolated(nonsending) public func write<Value>(
        transaction: ISO.`9075`.Transaction,
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
        _ body: sending (borrowing SQLite.Connection) throws -> sending Value
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    ) async throws -> sending Value {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            return try await publishing(transaction.scope, body)
        } catch {
            throw error.thrown
        }
    }

    // swift-format-ignore
    @_disfavoredOverload
    public func read<Value>(
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
        _ body: sending (borrowing SQLite.Connection) throws -> sending Value
        // swift-linter:disable:next untyped throws
        // REASON: the overload for a body with an untyped `throws`: what the body throws is any error, and it is thrown as the body threw it.
    ) throws -> sending Value {
        do throws(ISO.`9075`.Failure<any Swift.Error>) {
            return try direct.run(readers == nil ? .guardedRead : .read, body)
        } catch {
            throw error.thrown
        }
    }
}

extension ISO.`9075`.Failure {
    var thrown: any Swift.Error {
        switch self {
        case .database(let error): error
        case .body(let error): (error as? ISO.`9075`.Failure<any Swift.Error>)?.thrown ?? error
        }
    }
}

extension SQLite.Database {
    @_disfavoredOverload
    nonisolated(nonsending) public func write<Value, Thrown: Swift.Error>(
        transaction: ISO.`9075`.Transaction,
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try await publishing(transaction.scope, body)
    }

    nonisolated(nonsending) public func write<Value>(
        transaction: ISO.`9075`.Transaction,
        _ body: sending (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> sending Value
    ) async throws(ISO.`9075`.Error) -> sending Value {
        do throws(ISO.`9075`.Failure<ISO.`9075`.Error>) {
            return try await publishing(transaction.scope, body)
        } catch {
            throw error.error
        }
    }

    @_disfavoredOverload
    public func read<Value, Thrown: Swift.Error>(
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try direct.run(readers == nil ? .guardedRead : .read, body)
    }

    public func read<Value>(
        _ body: sending (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> sending Value
    ) throws(ISO.`9075`.Error) -> sending Value {
        do throws(ISO.`9075`.Failure<ISO.`9075`.Error>) {
            return try direct.run(readers == nil ? .guardedRead : .read, body)
        } catch {
            throw error.error
        }
    }

    nonisolated(nonsending) public func alter<Value, Thrown: Swift.Error>(
        _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) async throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try await publishing(.schema, body)
    }

    package func write<Value, Thrown: Swift.Error>(
        onCaller body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
    ) throws(ISO.`9075`.Failure<Thrown>) -> sending Value {
        try writer.slot.run(.write, body)
    }

    package nonisolated(nonsending) func settled() async {
        await writer.settled()
    }

    nonisolated(nonsending) public func backup(to destination: SQLite.Database) async throws(SQLite.Error) {
        try await destination.writer.restore(from: direct)
    }

    nonisolated(nonsending) public func vacuum(into path: Path::Path) async throws(SQLite.Error) {
        let statement = "VACUUM INTO '" + path.string.replacing("'", with: "''") + "'"
        let lease = try readers?.lease()
        defer { if let lease { readers?.release(lease) } }
        do throws(ISO.`9075`.Failure<SQLite.Error>) {
            try await (lease?.worker ?? writer).run(.bare) { (connection: borrowing SQLite.Connection) throws(SQLite.Error) in
                try connection.core.control(statement)
            }
        } catch {
            switch error {
            case .database(let error): throw SQLite.Error(error)
            case .body(let error): throw error
            }
        }
    }

    public func close() {
        var slots = readers?.close() ?? []
        slots.append(direct)
        if let checkpointer { slots.append(checkpointer.slot) }
        slots.append(writer.slot)
        if let holder { slots.append(holder) }
        var detached: [SQLite.Connection.Core] = []
        detached.reserveCapacity(slots.count)
        for slot in slots {
            if let core = slot.detach() { detached.append(core) }
        }
        detached.removeAll()
    }
}

extension SQLite.Database {
    public func schema() async throws(ISO.`9075`.Error) -> ISO.`9075`.Schema {
        let rows = try await read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> [(table: String, column: ISO.`9075`.Schema.Column)] in
            try connection.fetchAll(
                #"""
                SELECT m."name", p."name", p."type", p."notnull", p."pk"
                FROM "sqlite_master" AS m JOIN pragma_table_info(m."name") AS p
                WHERE m."type" = 'table' AND m."name" NOT LIKE 'sqlite\_%' ESCAPE '\'
                ORDER BY m."name", p."cid"
                """#
            ) { row throws(ISO.`9075`.Error) -> (table: String, column: ISO.`9075`.Schema.Column) in
                guard case .text(let table) = try row.value(at: 0), case .text(let name) = try row.value(at: 1),
                    case .int(let notNull) = try row.value(at: 3), case .int(let key) = try row.value(at: 4)
                else { throw .decoding("a table_info row") }
                let declared = if case .text(let text) = try row.value(at: 2) { text } else { "" }
                return (table: table, column: ISO.`9075`.Schema.Column(name: name, kind: ISO.`9075`.Value.Kind(declared: declared), nullable: notNull == 0 && key == 0))
            }
        }
        return ISO.`9075`.Schema(columns: rows)
    }
}
