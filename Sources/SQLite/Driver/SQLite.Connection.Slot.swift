#if SQL
    internal import ISO_9075_3
    internal import Path
    internal import SQLite_Handle
    internal import SQLite_Handle_Error
    internal import SQLite_SQL
    internal import SQLite_Shims
    internal import Synchronization

    extension SQLite.Connection {
        final class Slot: Sendable {
            // SAFETY: the lock owns the non-copyable connection and gives one caller at a time synchronous use of SQLite's C handle; no await inside.
            private let core: Mutex<Core?>

            private let limit: Int?

            let threshold: Int?

            let logged = Atomic<Int>(0)

            init(path: Path::Path, flags: Int32, journal: Journal, configuration: SQLite.Configuration) throws(SQLite.Error) {
                let core = try Core(path: path, flags: flags)
                if let trace = configuration.trace { core.trace(trace) }
                core.busy(timeout: configuration.busyTimeout ?? .seconds(5))
                var limit: Int?
                var threshold: Int?
                switch journal {
                case .writeAheadLog:
                    try core.control("PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL")
                    try core.establishWriteAheadLog(at: path)
                    switch configuration.checkpoint {
                    case nil: break
                    case .automatic(let pages): core.checkpointAutomatically(at: pages)

                    case .concurrent(let pages, let most):
                        core.checkpointAutomatically(at: 0)
                        core.followLog(attachedAt: pages)
                        threshold = max(1, pages)
                        limit = max(1, pages, most)
                    }

                case .asFound: break
                }
                self.limit = limit
                self.threshold = threshold
                if let bytes = configuration.mapping {
                    try core.control("PRAGMA mmap_size = \(bytes)")
                }
                switch configuration.cache {
                case nil: break
                case .pages(let pages): try core.control("PRAGMA cache_size = \(max(0, pages))")
                case .kibibytes(let kibibytes): try core.control("PRAGMA cache_size = -\(max(0, kibibytes))")
                }
                try core.control("PRAGMA foreign_keys = \(configuration.foreignKeysEnabled ? "ON" : "OFF")")
                try core.control("PRAGMA case_sensitive_like = ON")
                core.enforced = configuration.foreignKeysEnabled
                for preparation in configuration.preparations {
                    do throws(ISO.`9075`.`3`.Error) {
                        try preparation(SQLite.Connection(core))
                    } catch {
                        throw SQLite.Error(error)
                    }
                }
                core.observers = configuration.observers
                self.core = Mutex(core)
            }
        }
    }

    extension SQLite.Connection.Slot {
        func run<Value, Thrown: Swift.Error>(
            _ scope: Scope,
            publishing receipt: SQLite.Hub.Receipt? = nil,
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            if Task.isCancelled { throw .database(ISO.`9075`.`3`.Error(SQLite.Error.cancelled)) }
            return try core.withLock { (core: inout sending SQLite.Connection.Core?) throws(ISO.`9075`.`3`.Failure<Thrown>) -> Value in
                guard let live = core else { throw .database(ISO.`9075`.`3`.Error(SQLite.Error.closed)) }
                live.track()
                do throws(SQLite.Error) {
                    try scope.begin(live)
                } catch {
                    throw .database(ISO.`9075`.`3`.Error(error))
                }
                live.footprint = SQLite.Footprint()
                let value: Value
                do throws(Thrown) {
                    value = try body(SQLite.Connection(live))
                } catch {
                    scope.abandon(live)
                    throw .body(error)
                }
                do throws(SQLite.Error) {
                    try scope.end(live)
                } catch {
                    scope.abandon(live)
                    throw .database(ISO.`9075`.`3`.Error(error))
                }
                if let receipt, !live.isInsideTransaction { receipt.hub.publish(on: live, into: receipt) }
                if let limit {
                    if live.logged >= limit, !live.isInsideTransaction {
                        live.checkpoint()
                        live.logged = 0
                    }
                    logged.store(live.logged, ordering: .relaxed)
                }
                return value
            }
        }

        func follow(_ hub: SQLite.Hub) {
            core.withLock { (core: inout sending SQLite.Connection.Core?) in
                core?.hub = hub
            }
        }

        func checkpoint() {
            core.withLock { (core: inout sending SQLite.Connection.Core?) in
                guard let live = core else { return }
                live.checkpoint()
            }
        }

        func detach() -> sending SQLite.Connection.Core? {
            core.withLock { (core: inout sending SQLite.Connection.Core?) -> sending SQLite.Connection.Core? in
                core.take()
            }
        }

        func restore(from source: SQLite.Connection.Slot) throws(SQLite.Error) {
            guard source !== self else {
                throw SQLite.Error(extendedCode: .misuse, message: "a database is not backed up to itself")
            }
            try core.withLock { (destination: inout sending SQLite.Connection.Core?) throws(SQLite.Error) in
                guard let destination else { throw .closed }
                let hub = destination.hub
                let address = unsafe UInt(bitPattern: destination.pointer)
                try source.core.withLock { (source: inout sending SQLite.Connection.Core?) throws(SQLite.Error) in
                    guard let source, let destination = unsafe OpaquePointer(bitPattern: address) else { throw .closed }
                    guard let backup = unsafe sqlite3_backup_init(destination, "main", source.pointer, "main") else {
                        throw unsafe SQLite.Error(connection: destination)
                    }
                    let stepped = unsafe sqlite3_backup_step(backup, -1)
                    let finished = unsafe sqlite3_backup_finish(backup)
                    guard stepped == SQLITE_DONE else { throw SQLite.Error(code: stepped) }
                    guard finished == SQLITE_OK else { throw unsafe SQLite.Error(connection: destination) }
                }
                hub?.give(SQLite.Commit.Tally(), followed: [], written: SQLite.Region(everything: true))
            }
        }
    }

    extension SQLite.Connection.Slot.Scope {
        fileprivate func begin(_ core: SQLite.Connection.Core) throws(SQLite.Error) {
            switch self {
            case .read: try core.open("BEGIN DEFERRED TRANSACTION")

            case .guardedRead:
                try core.open("BEGIN DEFERRED TRANSACTION")
                core.guarded = true

            case .write, .rollback: try core.open("BEGIN IMMEDIATE TRANSACTION")
            case .bare: break

            case .schema:
                if core.enforced { try core.control("PRAGMA foreign_keys = OFF") }
                do throws(SQLite.Error) {
                    try core.open("BEGIN IMMEDIATE TRANSACTION")
                } catch {
                    abandon(core)
                    throw error
                }
            }
        }

        fileprivate func end(_ core: SQLite.Connection.Core) throws(SQLite.Error) {
            switch self {
            case .read, .write: try core.transact("COMMIT TRANSACTION")

            case .guardedRead:
                core.guarded = false
                try core.transact("COMMIT TRANSACTION")

            case .rollback: try core.transact("ROLLBACK TRANSACTION")

            case .bare:
                guard core.isInsideTransaction else { return }
                throw SQLite.Error(extendedCode: .misuse, message: "a write without a transaction ended inside a transaction it began")

            case .schema:
                if core.enforced {
                    guard core.consistent else {
                        throw SQLite.Error(
                            extendedCode: .constraint(.foreign),
                            message: "a change of schema left a row whose foreign key refers to no row"
                        )
                    }
                }
                try core.transact("COMMIT TRANSACTION")
                if core.enforced { try core.control("PRAGMA foreign_keys = ON") }
            }
        }

        fileprivate func abandon(_ core: SQLite.Connection.Core) {
            core.guarded = false
            if core.isInsideTransaction {
                do throws(SQLite.Error) { try core.transact("ROLLBACK TRANSACTION") } catch {}
            }
            if case .schema = self, core.enforced {
                do throws(SQLite.Error) { try core.control("PRAGMA foreign_keys = ON") } catch {}
            }
        }
    }
#endif
