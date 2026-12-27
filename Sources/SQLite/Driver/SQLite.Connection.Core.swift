#if SQL
    internal import Byte
    internal import Cardinal
    internal import IETF_RFC_9562
    internal import ISO_9075_3
    package import Path
    internal import SQL
    internal import SQLite_Handle
    public import SQLite_Handle_Error
    internal import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Connection {
        @safe
        @usableFromInline
        final class Core {
            let handle: SQLite.Handle

            private var statements: [String: Kept]

            private var pending = SQLite.Footprint()

            var footprint = SQLite.Footprint()

            var guarded = false

            var enforced = false

            var logged = 0

            private var attachedThreshold: Int32 = 1_000

            private var shielded = false

            private var opening = false

            private var patience: Int32 = 0

            private var abandoned = false

            var publishing = false

            private var tracer: (@Sendable (String) -> Void)?

            private var raised: SQLite.Error?

            var observers: SQL.Observation.Observers?

            var hub: SQLite.Hub?

            private var committing = false

            var ledger: Ledger?

            init(path: Path::Path, flags: Int32) throws(SQLite.Error) {
                guard sqlite3_libversion_number() >= Self.lowestVersion else {
                    throw SQLite.Error(
                        extendedCode: .misuse,
                        message: "the system's SQLite is \(unsafe String(cString: sqlite3_libversion())); the driver needs 3.29.0 or later"
                    )
                }
                let handle = try SQLite.Handle(
                    filename: SQLite.Handle.Filename(rawValue: path.string),
                    options: SQLite.Handle.Options(rawValue: flags).union(.nomutex)
                )
                let opened = unsafe handle.pointer
                self.handle = handle
                self.statements = [:]
                unsafe sqlite3_extended_result_codes(opened, 1)
                let configured = unsafe sqlite_shims_disable_double_quoted_strings(opened)
                guard configured == SQLITE_OK else {
                    throw SQLite.Error(code: configured)
                }
                unsafe sqlite3_progress_handler(
                    opened,
                    2048,
                    { context in
                        guard let context = unsafe context else { return 0 }
                        let core = unsafe Unmanaged<Core>.fromOpaque(context).takeUnretainedValue()
                        return !core.shielded && !core.publishing && Task.isCancelled ? 1 : 0
                    },
                    unsafe Unmanaged.passUnretained(self).toOpaque()
                )
                unsafe sqlite3_set_authorizer(
                    opened,
                    { context, action, first, second, _, trigger in
                        guard let context = unsafe context else { return SQLITE_OK }
                        let core = unsafe Unmanaged<Core>.fromOpaque(context).takeUnretainedValue()
                        switch action {
                        case SQLITE_READ:
                            if let first = unsafe first { core.pending.reads.tables.insert(unsafe String(cString: first)) }

                        case SQLITE_INSERT, SQLITE_UPDATE, SQLITE_DELETE:
                            if let first = unsafe first { core.pending.writes.tables.insert(unsafe String(cString: first)) }
                            if core.ledger != nil, let first = unsafe first {
                                let write = Effect.Write(
                                    table: unsafe String(cString: first),
                                    column: unsafe second.map { unsafe String(cString: $0) },
                                    trigger: unsafe trigger.map { unsafe String(cString: $0) }
                                )
                                core.pending.effect = Effect(writes: [write]).union(core.pending.effect)
                            }

                        case SQLITE_SAVEPOINT:
                            if core.ledger != nil, let first = unsafe first, let second = unsafe second {
                                core.pending.effect = unsafe Effect(
                                    savepoint: Effect.Savepoint(operation: String(cString: first), name: String(cString: second))
                                )
                            }

                        case SQLITE_SELECT, SQLITE_FUNCTION, SQLITE_TRANSACTION, SQLITE_RECURSIVE:
                            break

                        case SQLITE_PRAGMA:
                            if unsafe second != nil { core.pending.writes.everything = true }

                        default:
                            core.pending.writes.everything = true
                        }
                        return SQLITE_OK
                    },
                    unsafe Unmanaged.passUnretained(self).toOpaque()
                )
                _ = unsafe sqlite3_commit_hook(
                    opened,
                    { context in
                        guard let context = unsafe context else { return 0 }
                        unsafe Unmanaged<Core>.fromOpaque(context).takeUnretainedValue().committing = true
                        return 0
                    },
                    unsafe Unmanaged.passUnretained(self).toOpaque()
                )
                _ = unsafe sqlite3_rollback_hook(
                    opened,
                    { context in
                        guard let context = unsafe context else { return }
                        let core = unsafe Unmanaged<Core>.fromOpaque(context).takeUnretainedValue()
                        core.committing = false
                        core.ledger?.undo()
                        core.hub?.rolledBack()
                    },
                    unsafe Unmanaged.passUnretained(self).toOpaque()
                )
            }

            deinit {
                statements = [:]
                unsafe sqlite3_progress_handler(pointer, 0, nil, nil)
                _ = unsafe sqlite3_busy_handler(pointer, nil, nil)
                _ = unsafe sqlite3_trace_v2(pointer, 0, nil, nil)
                unsafe sqlite3_wal_hook(pointer, nil, nil)
                _ = unsafe sqlite3_commit_hook(pointer, nil, nil)
                _ = unsafe sqlite3_rollback_hook(pointer, nil, nil)
                _ = unsafe sqlite3_update_hook(pointer, nil, nil)
                unsafe sqlite3_set_authorizer(pointer, nil, nil)
            }
        }
    }

    extension SQLite.Connection.Core {
        static let lowestVersion: Int32 = 3_029_000

        var pointer: OpaquePointer { unsafe handle.pointer }

        var isInsideTransaction: Bool { handle.isInsideTransaction }

        var changes: Int { handle.changes }

        func run(script: String) throws(SQLite.Error) {
            shielded = true
            defer { shielded = false }
            if guarded { _ = unsafe sqlite3_exec(pointer, "PRAGMA query_only = 1", nil, nil, nil) }
            defer {
                if guarded { _ = unsafe sqlite3_exec(pointer, "PRAGMA query_only = 0", nil, nil, nil) }
            }
            try perform(script)
        }

        func control(_ script: String) throws(SQLite.Error) {
            shielded = true
            let outer = footprint
            defer {
                shielded = false
                footprint = outer
            }
            try perform(script)
        }

        private func perform(_ script: String) throws(SQLite.Error) {
            defer { pending = SQLite.Footprint() }
            var rest = Substring(script)
            while !rest.isEmpty {
                guard perform(statement: &rest) else { throw failure(script) }
            }
        }

        private func perform(statement rest: inout Substring) -> Bool {
            pending = SQLite.Footprint()
            var statement: SQLite.Statement
            do throws(SQLite.Error) {
                guard let prepared = try handle.prepare(&rest) else { return true }
                statement = prepared
            } catch {
                return false
            }
            let source = ledger == nil ? nil : statement.sql
            if let source { resolve(source) }
            let prepared = pending
            let readonly = statement.isReadonly
            let mark = mark()
            var succeeded = true
            do throws(SQLite.Error) {
                while try statement.step() != nil {}
                try statement.finalize()
            } catch {
                succeeded = false
            }
            if let source, pending.effect?.writes != prepared.effect?.writes { resolve(source) }
            let compiled = pending
            footprint.formUnion(compiled)
            settle(mark, compiled, readonly: readonly, failed: !succeeded)
            ended()
            return succeeded
        }

        private func resolve(_ sql: String) {
            guard ledger != nil, let effect = pending.effect else { return }
            let compiled = pending
            let resolved = unsafe effect.resolved(sql, on: pointer)
            pending = compiled
            pending.effect = resolved
        }

        private func blank() throws(SQLite.Error) -> (kept: Kept, cached: Bool, footprint: SQLite.Footprint) {
            do throws(ISO.`9075`.`3`.Error) {
                return try prepare("SELECT 1 WHERE 0")
            } catch {
                throw SQLite.Error(error)
            }
        }

        private func forget() {
            statements = [:]
        }

        private func ended() {
            guard committing else {
                guard let followed = ledger?.followed, unsafe sqlite3_txn_state(pointer, nil) == SQLITE_TXN_NONE else { return }
                if let tally = ledger?.take(), tally.everything {
                    hub?.give(tally, followed: followed, written: footprint.writes)
                }
                return
            }
            committing = false
            guard let hub else { return }
            if hub.isWatched, !isInsideTransaction {
                hub.give(ledger?.take() ?? SQLite.Commit.Tally(), followed: ledger?.followed ?? [], written: footprint.writes)
            }
            guard unsafe sqlite3_txn_state(pointer, nil) == SQLITE_TXN_NONE else { return }
            hub.committed(on: self)
        }

        func track() {
            guard let hub, hub.isWatched else {
                guard ledger != nil else { return }
                ledger = nil
                _ = unsafe sqlite3_update_hook(pointer, nil, nil)
                return
            }
            if ledger == nil {
                forget()
                _ = unsafe sqlite3_update_hook(
                    pointer,
                    { context, operation, database, table, id in
                        guard let context = unsafe context, let database = unsafe database, let table = unsafe table else { return }
                        let row: SQLite.Commit.Row =
                            switch operation {
                            case SQLITE_INSERT: .inserted
                            case SQLITE_DELETE: .deleted
                            default: .updated
                            }
                        unsafe Unmanaged<SQLite.Connection.Core>.fromOpaque(context).takeUnretainedValue()
                            .ledger?.report(row, id, in: String(cString: table), of: String(cString: database))
                    },
                    unsafe Unmanaged.passUnretained(self).toOpaque()
                )
            }
            ledger = Ledger(followed: hub.followed)
        }

        private func mark() -> Mark? {
            guard ledger != nil else { return nil }
            return ledger?.mark(changed: unsafe sqlite3_total_changes64(pointer))
        }

        private func settle(_ mark: Mark?, _ footprint: SQLite.Footprint, readonly: Bool, failed: Bool) {
            guard let mark else { return }
            let changed = unsafe sqlite3_total_changes64(pointer)
            ledger?.settle(mark, footprint, changed: changed, readonly: readonly, failed: failed)
        }

        var consistent: Bool {
            unsafe sqlite3_exec(pointer, "PRAGMA foreign_key_check", { _, _, _, _ in 1 }, nil, nil) == SQLITE_OK
        }

        func transact(_ statement: String) throws(SQLite.Error) {
            shielded = true
            defer {
                shielded = false
                pending = SQLite.Footprint()
            }
            let prepared: (kept: Kept, cached: Bool, footprint: SQLite.Footprint)
            do throws(ISO.`9075`.`3`.Error) {
                prepared = try prepare(statement)
            } catch {
                throw SQLite.Error(error)
            }
            let kept = prepared.kept
            let mark = mark()
            defer {
                if prepared.cached { kept.statement.reset() }
            }
            do throws(SQLite.Error) {
                try Self.exhaust(&kept.statement)
            } catch {
                settle(mark, prepared.footprint, readonly: true, failed: true)
                ended()
                throw failure(statement)
            }
            settle(mark, prepared.footprint, readonly: true, failed: false)
            ended()
        }

        func measure<Value>(_ body: () -> Value) -> (value: Value, reads: SQLite.Region) {
            let outer = footprint
            footprint = SQLite.Footprint()
            defer { footprint = outer }
            let value = body()
            return (value, footprint.reads)
        }

        func trace(_ tracer: @escaping @Sendable (String) -> Void) {
            self.tracer = tracer
            _ = unsafe sqlite3_trace_v2(
                pointer,
                UInt32(SQLITE_TRACE_STMT),
                { _, context, _, text in
                    guard let context = unsafe context, let text = unsafe text else { return 0 }
                    let core = unsafe Unmanaged<SQLite.Connection.Core>.fromOpaque(context).takeUnretainedValue()
                    let sql = unsafe String(cString: text.assumingMemoryBound(to: CChar.self))
                    if !sql.hasPrefix("--") { core.tracer?(sql) }
                    return 0
                },
                unsafe Unmanaged.passUnretained(self).toOpaque()
            )
        }

        func busy(timeout: Duration) {
            let (seconds, attoseconds) = timeout.components
            patience = Int32(clamping: seconds * 1000 + attoseconds / 1_000_000_000_000_000)
            _ = unsafe sqlite3_busy_handler(
                pointer,
                { context, count in
                    guard let context = unsafe context else { return 0 }
                    return unsafe Unmanaged<SQLite.Connection.Core>.fromOpaque(context).takeUnretainedValue().wait(count) ? 1 : 0
                },
                unsafe Unmanaged.passUnretained(self).toOpaque()
            )
        }

        private func wait(_ count: Int32) -> Bool {
            abandoned = !publishing && (opening || !shielded) && Task.isCancelled
            guard !abandoned else { return false }
            let delays: [Int32] = [1, 2, 5, 10, 15, 20, 25, 25, 25, 50, 50, 100]
            let past = Int(count)
            let waited = delays.prefix(past).reduce(0, +) + 100 * Int32(clamping: max(0, past - delays.count))
            let delay = min(past < delays.count ? delays[past] : 100, patience - waited)
            guard delay > 0 else { return false }
            _ = sqlite3_sleep(delay)
            return true
        }

        func raise(_ error: SQLite.Error) -> Int32 {
            raised = error
            return SQLITE_ERROR
        }

        private func failure(_ statement: String) -> SQLite.Error {
            if let raised {
                self.raised = nil
                return SQLite.Error(extendedCode: raised.extendedCode, message: raised.message, statement: statement)
            }
            let error = unsafe SQLite.Error(connection: pointer, statement: statement)
            defer { abandoned = false }
            return abandoned && error.code == .busy ? .cancelled : error
        }

        func open(_ statement: String) throws(SQLite.Error) {
            opening = true
            defer { opening = false }
            try transact(statement)
        }

        func checkpointAutomatically(at pages: Int) {
            unsafe sqlite3_wal_autocheckpoint(pointer, Int32(clamping: max(0, pages)))
        }

        func followLog(attachedAt pages: Int) {
            attachedThreshold = Int32(clamping: max(1, pages))
            unsafe sqlite3_wal_hook(
                pointer,
                { context, connection, name, pages in
                    guard let context = unsafe context else { return SQLITE_OK }
                    let core = unsafe Unmanaged<SQLite.Connection.Core>.fromOpaque(context).takeUnretainedValue()
                    if let name = unsafe name, unsafe String(cString: name) != "main" {
                        if pages >= core.attachedThreshold {
                            _ = unsafe sqlite3_wal_checkpoint_v2(connection, name, SQLITE_CHECKPOINT_PASSIVE, nil, nil)
                        }
                    } else {
                        core.logged = Int(pages)
                    }
                    return SQLITE_OK
                },
                unsafe Unmanaged.passUnretained(self).toOpaque()
            )
        }

        func checkpoint() {
            shielded = true
            defer { shielded = false }
            _ = unsafe sqlite3_wal_checkpoint_v2(pointer, "main", SQLITE_CHECKPOINT_PASSIVE, nil, nil)
        }

        func establishWriteAheadLog(at path: Path::Path) throws(SQLite.Error) {
            var persistent: Int32 = 0
            _ = unsafe sqlite3_file_control(pointer, nil, SQLITE_FCNTL_PERSIST_WAL, &persistent)
            try control("SELECT 1 FROM sqlite_master LIMIT 1")
            var exists: Int32 = 0
            let vfs = unsafe sqlite3_vfs_find(nil)
            _ = unsafe vfs?.pointee.xAccess?(vfs, path.string + "-wal", SQLITE_ACCESS_EXISTS, &exists)
            guard exists == 0 else { return }
            let versions: [ISO.`9075`.`2`.Value]
            do throws(ISO.`9075`.`3`.Error) {
                versions = try SQLite.Connection(self).fetchAll("PRAGMA user_version") { row throws(ISO.`9075`.`3`.Error) in
                    try row.value(at: 0)
                }
            } catch {
                throw SQLite.Error(error)
            }
            guard case .int(let version)? = versions.first else { return }
            try control("PRAGMA user_version = \(version)")
        }

        func step(
            _ rendering: ISO.`9075`.`2`.Rendering,
            _ body: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> ISO.`9075`.`3`.Iteration
        ) throws(ISO.`9075`.`3`.Error) {
            guard let observers else { return try stepping(rendering, body) }
            let before = unsafe sqlite3_total_changes64(pointer)
            var returned: UInt = 0
            try observers.measure(rendering.sql) { () throws(ISO.`9075`.`3`.Error) in
                try stepping(rendering) { row throws(ISO.`9075`.`3`.Error) in
                    returned += 1
                    return try body(row)
                }
            } rows: { () -> Cardinal in
                if returned > 0 { return Cardinal(returned) }
                return unsafe sqlite3_total_changes64(pointer) == before ? 0 : Cardinal(UInt(clamping: changes))
            }
        }

        private func stepping(
            _ rendering: ISO.`9075`.`2`.Rendering,
            _ body: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> ISO.`9075`.`3`.Iteration
        ) throws(ISO.`9075`.`3`.Error) {
            if !publishing, Task.isCancelled { throw ISO.`9075`.`3`.Error(SQLite.Error.cancelled) }
            let sql = rendering.sql.isEmpty ? "SELECT 1 WHERE 0" : rendering.sql
            var (kept, cached, compiled) = try prepare(sql)
            footprint.formUnion(compiled)
            let readonly = kept.statement.isReadonly
            let mark = mark()
            var failed = true
            defer { ended() }
            defer { settle(mark, compiled, readonly: readonly, failed: failed) }
            defer {
                if !pending.isEmpty {
                    resolve(sql)
                    compiled.formUnion(pending)
                    footprint.formUnion(pending)
                    if cached { statements[sql]?.footprint.formUnion(pending) }
                    pending = SQLite.Footprint()
                }
                if cached {
                    kept.statement.reset()
                    kept.statement.unbind()
                }
            }
            if guarded, !readonly {
                throw ISO.`9075`.`3`.Error(
                    SQLite.Error(extendedCode: .readonly, message: "attempt to write a readonly database", statement: sql)
                )
            }
            for (index, value) in zip(1..., rendering.values) {
                try value.bind(to: &kept.statement, at: Ordinal(UInt(index)))
            }
            try rows(&kept.statement, of: sql, readonly: readonly, body)
            failed = false
        }

        private func rows(
            _ statement: inout SQLite.Statement,
            of sql: String,
            readonly: Bool,
            _ body: (SQLite.Connection.Row) throws(ISO.`9075`.`3`.Error) -> ISO.`9075`.`3`.Iteration
        ) throws(ISO.`9075`.`3`.Error) {
            var columns: [String]?
            var stopped = false
            var thrown: ISO.`9075`.`3`.Error?
            do throws(SQLite.Error) {
                while let row = try statement.step() {
                    if stopped { continue }
                    if columns == nil {
                        var found: [String] = []
                        for index in 0..<row.count { found.append(try row.name(at: Ordinal(UInt(index)))) }
                        columns = found
                    }
                    let names = columns ?? []
                    do throws(ISO.`9075`.`3`.Error) {
                        stopped = try body(SQLite.Connection.Row(self, row: row, columns: names)) == .stop
                    } catch {
                        thrown = error
                    }
                    if thrown != nil { break }
                    if stopped, readonly { return }
                }
            } catch {
                throw ISO.`9075`.`3`.Error(failure(sql))
            }
            if let thrown { throw thrown }
        }

        private static func exhaust(_ statement: inout SQLite.Statement) throws(SQLite.Error) {
            while try statement.step() != nil {}
        }

        private func prepare(
            _ sql: String
        ) throws(ISO.`9075`.`3`.Error) -> (kept: Kept, cached: Bool, footprint: SQLite.Footprint) {
            if let kept = statements[sql], unsafe sqlite3_stmt_busy(kept.pointer) == 0 {
                return (kept, true, kept.footprint)
            }
            pending = SQLite.Footprint()
            raised = nil
            defer { pending = SQLite.Footprint() }
            var rest = Substring(sql)
            let kept: Kept
            do throws(SQLite.Error) {
                let first = try handle.prepare(&rest, options: .persistent)
                guard !rest.utf8.contains(where: { !Self.isBlank($0) }) else {
                    throw SQLite.Error(extendedCode: .misuse, message: "more than one statement in one execution", statement: sql)
                }
                guard let first else { return try blank() }
                resolve(sql)
                kept = Kept(first, footprint: pending)
            } catch {
                throw ISO.`9075`.`3`.Error(error.extendedCode == .misuse ? error : failure(sql))
            }
            if statements[sql] == nil {
                statements[sql] = kept
                return (kept, true, pending)
            }
            return (kept, false, pending)
        }

        private static func isBlank(_ character: UInt8) -> Bool {
            character == 0x20 || character == 0x09 || character == 0x0A || character == 0x0D || character == 0x3B
        }

        static func value(_ row: borrowing SQLite.Statement.Row, _ index: Ordinal) throws(SQLite.Error) -> ISO.`9075`.`2`.Value {
            switch try row.kind(at: index) {
            case .integer: .int(try row.integer(at: index))
            case .real: .double(try row.real(at: index))

            case .text:
                if let bytes = try row.blob(at: index) {
                    .text(bytes.withUnsafeBytes { unsafe String(decoding: $0, as: UTF8.self) })
                } else {
                    .text("")
                }

            case .blob:
                if let bytes = try row.blob(at: index) {
                    .blob(bytes.withUnsafeBytes { unsafe [Byte](copying: $0) })
                } else {
                    .blob([])
                }

            case .null: .null
            }
        }
    }

    extension ISO.`9075`.`2`.Value {
        fileprivate func bind(to statement: inout SQLite.Statement, at index: Ordinal) throws(ISO.`9075`.`3`.Error) {
            do throws(SQLite.Error) {
                switch self {
                case .null: try statement.bind(null: index)
                case .bool(let bool): try statement.bind(integer: bool ? 1 : 0, at: index)
                case .int(let int): try statement.bind(integer: int, at: index)
                case .double(let double): try statement.bind(real: double, at: index)
                case .text(let text), .decimal(let text): try statement.bind(text: text, at: index)

                case .timestamp(let instant):
                    let text: String
                    do throws(ISO.`9075`.`2`.Value.Failure) {
                        text = try ISO.`9075`.`2`.Literal.timestamp(instant)
                    } catch {
                        throw SQLite.Error(ISO.`9075`.`3`.Error.binding(error))
                    }
                    try statement.bind(text: text, at: index)

                case .uuid(let uuid): try statement.bind(text: String(uuid).lowercased(), at: index)

                case .json(let bytes):
                    try statement.bind(text: bytes.withUnsafeBytes { unsafe String(decoding: $0, as: UTF8.self) }, at: index)

                case .blob(let blob):
                    if blob.isEmpty {
                        try statement.bind(zeroes: 0, at: index)
                    } else {
                        try unsafe statement.bind(blob: blob.span.bytes, at: index)
                    }

                case .array: throw SQLite.Error(ISO.`9075`.`3`.Error.binding(ISO.`9075`.`2`.Value.Failure("SQLite has no array values")))
                case .invalid(let failure): throw SQLite.Error(ISO.`9075`.`3`.Error.binding(failure))
                }
            } catch {
                throw ISO.`9075`.`3`.Error(error)
            }
        }
    }

    extension SQLite.Connection {
        package static func create(at path: Path::Path) throws(SQLite.Error) {
            _ = try Core(path: path, flags: SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE)
        }
    }

    extension SQLite.Connection.Core {
        var fts5: UnsafeMutablePointer<fts5_api>? { unsafe sqlite_shims_fts5(pointer) }
    }
#endif
