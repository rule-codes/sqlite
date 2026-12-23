internal import Byte
internal import Cardinal
internal import IETF_RFC_4122
internal import ISO_9075_Call_Level_Interface
package import Path
internal import SQL
public import SQLite_SQL
internal import SQLite_Shims

extension SQLite.Connection {
    @safe
    @usableFromInline
    final class Core {
        let pointer: OpaquePointer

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
            var opened: OpaquePointer?
            let code = unsafe sqlite3_open_v2(path.string, &opened, flags | SQLITE_OPEN_NOMUTEX, nil)
            guard code == SQLITE_OK, let opened = unsafe opened else {
                let error =
                    unsafe opened.map { unsafe SQLite.Error(connection: $0) } ?? SQLite.Error(code: code)
                unsafe sqlite3_close_v2(opened)
                throw SQLite.Error(extendedCode: error.extendedCode, message: error.message.map { "\($0): \(path)" })
            }
            unsafe self.pointer = opened
            unsafe self.statements = [:]
            unsafe sqlite3_extended_result_codes(opened, 1)
            let configured = unsafe sqlite_shims_disable_double_quoted_strings(opened)
            guard configured == SQLITE_OK else {
                unsafe sqlite3_close_v2(opened)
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
                            core.pending.effect = core.pending.effect ?? Effect()
                            core.pending.effect?.writes.insert(
                                Effect.Write(
                                    table: unsafe String(cString: first),
                                    column: unsafe second.map { unsafe String(cString: $0) },
                                    trigger: unsafe trigger.map { unsafe String(cString: $0) }
                                )
                            )
                        }

                    case SQLITE_SAVEPOINT:
                        if core.ledger != nil, let first = unsafe first, let second = unsafe second {
                            core.pending.effect = core.pending.effect ?? Effect()
                            core.pending.effect?.savepoint = unsafe Effect.Savepoint(
                                operation: String(cString: first),
                                name: String(cString: second)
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
            for unsafe statement in unsafe statements.values { unsafe sqlite3_finalize(statement.pointer) }
            unsafe sqlite3_progress_handler(pointer, 0, nil, nil)
            _ = unsafe sqlite3_busy_handler(pointer, nil, nil)
            _ = unsafe sqlite3_trace_v2(pointer, 0, nil, nil)
            unsafe sqlite3_wal_hook(pointer, nil, nil)
            _ = unsafe sqlite3_commit_hook(pointer, nil, nil)
            _ = unsafe sqlite3_rollback_hook(pointer, nil, nil)
            _ = unsafe sqlite3_update_hook(pointer, nil, nil)
            unsafe sqlite3_set_authorizer(pointer, nil, nil)
            unsafe sqlite3_close_v2(pointer)
        }
    }
}

extension SQLite.Connection.Core {
    static let lowestVersion: Int32 = 3_029_000

    var isInsideTransaction: Bool { unsafe sqlite3_get_autocommit(pointer) == 0 }

    var changes: Int { Int(unsafe sqlite3_changes(pointer)) }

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
        let code = script.withCString { start in
            var rest: UnsafePointer<CChar>? = unsafe start
            while let text = unsafe rest, unsafe text.pointee != 0 {
                let code = unsafe perform(text, rest: &rest)
                guard code == SQLITE_OK else { return code }
            }
            return SQLITE_OK
        }
        guard code == SQLITE_OK else { throw failure(script) }
    }

    @unsafe
    private func perform(_ text: UnsafePointer<CChar>, rest: inout UnsafePointer<CChar>?) -> Int32 {
        pending = SQLite.Footprint()
        var opened: OpaquePointer?
        var code = unsafe sqlite3_prepare_v2(pointer, text, -1, &opened, &rest)
        guard code == SQLITE_OK, let statement = unsafe opened else { return code }
        let source = ledger == nil ? nil : unsafe sqlite3_sql(statement).map { unsafe String(cString: $0) }
        if let source { resolve(source) }
        let prepared = pending
        let readonly = unsafe sqlite3_stmt_readonly(statement) != 0
        let mark = mark()
        repeat { code = unsafe sqlite3_step(statement) } while code == SQLITE_ROW
        code = unsafe sqlite3_finalize(statement)
        if let source, pending.effect?.writes != prepared.effect?.writes { resolve(source) }
        let compiled = pending
        footprint.formUnion(compiled)
        settle(mark, compiled, readonly: readonly, failed: code != SQLITE_OK)
        ended()
        return code
    }

    private func resolve(_ sql: String) {
        guard ledger != nil, var effect = pending.effect else { return }
        let compiled = pending
        unsafe effect.resolve(sql, on: pointer)
        pending = compiled
        pending.effect = effect
    }

    private func forget() {
        for unsafe statement in unsafe statements.values { unsafe sqlite3_finalize(statement.pointer) }
        unsafe statements = [:]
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
        let prepared: (statement: OpaquePointer, cached: Bool, footprint: SQLite.Footprint)
        do throws(ISO.`9075`.Error) {
            unsafe prepared = try prepare(statement)
        } catch {
            throw SQLite.Error(error)
        }
        let mark = mark()
        defer {
            if unsafe prepared.cached {
                unsafe sqlite3_reset(prepared.statement)
            } else {
                unsafe sqlite3_finalize(prepared.statement)
            }
        }
        while true {
            switch unsafe sqlite3_step(prepared.statement) {
            case SQLITE_ROW: continue

            case SQLITE_DONE:
                unsafe settle(mark, prepared.footprint, readonly: true, failed: false)
                ended()
                return

            default:
                unsafe settle(mark, prepared.footprint, readonly: true, failed: true)
                ended()
                throw failure(statement)
            }
        }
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
        let versions: [ISO.`9075`.Value]
        do throws(ISO.`9075`.Error) {
            versions = try SQLite.Connection(self).fetchAll("PRAGMA user_version") { row throws(ISO.`9075`.Error) in
                try row.value(at: 0)
            }
        } catch {
            throw SQLite.Error(error)
        }
        guard case .int(let version)? = versions.first else { return }
        try control("PRAGMA user_version = \(version)")
    }

    func step(
        _ rendering: ISO.`9075`.Rendering,
        first: Bool = false,
        _ body: (SQLite.Connection.Row) throws(ISO.`9075`.Error) -> Void
    ) throws(ISO.`9075`.Error) {
        guard let observers else { return try stepping(rendering, first: first, body) }
        let before = unsafe sqlite3_total_changes64(pointer)
        var returned: UInt = 0
        try observers.measure(rendering.sql) { () throws(ISO.`9075`.Error) in
            try stepping(rendering, first: first) { row throws(ISO.`9075`.Error) in
                returned += 1
                try body(row)
            }
        } rows: { () -> Cardinal in
            if returned > 0 { return Cardinal(returned) }
            return unsafe sqlite3_total_changes64(pointer) == before ? 0 : Cardinal(UInt(clamping: changes))
        }
    }

    private func stepping(
        _ rendering: ISO.`9075`.Rendering,
        first: Bool,
        _ body: (SQLite.Connection.Row) throws(ISO.`9075`.Error) -> Void
    ) throws(ISO.`9075`.Error) {
        if !publishing, Task.isCancelled { throw ISO.`9075`.Error(SQLite.Error.cancelled) }
        let sql = rendering.sql.isEmpty ? "SELECT 1 WHERE 0" : rendering.sql
        var (statement, cached, compiled) = unsafe try prepare(sql)
        footprint.formUnion(compiled)
        let readonly = unsafe sqlite3_stmt_readonly(statement) != 0
        let mark = mark()
        var failed = true
        defer { ended() }
        defer { settle(mark, compiled, readonly: readonly, failed: failed) }
        defer {
            if !pending.isEmpty {
                resolve(sql)
                compiled.formUnion(pending)
                footprint.formUnion(pending)
                if cached { unsafe statements[sql]?.footprint.formUnion(pending) }
                pending = SQLite.Footprint()
            }
            if cached {
                unsafe sqlite3_reset(statement)
                unsafe sqlite3_clear_bindings(statement)
            } else {
                unsafe sqlite3_finalize(statement)
            }
        }
        if guarded, !readonly {
            throw ISO.`9075`.Error(
                SQLite.Error(extendedCode: .readonly, message: "attempt to write a readonly database", statement: sql)
            )
        }
        for (index, value) in zip(Int32(1)..., rendering.values) {
            let code = unsafe try value.bind(to: statement, at: index)
            guard code == SQLITE_OK else { throw unsafe ISO.`9075`.Error(SQLite.Error(connection: pointer, statement: sql)) }
        }
        let count = unsafe sqlite3_column_count(statement)
        var columns: [String]?
        var seen = false
        while true {
            switch unsafe sqlite3_step(statement) {
            case SQLITE_ROW where first && seen:
                continue

            case SQLITE_ROW:
                let names =
                    columns
                    ?? (0..<count).map { unsafe String(cString: sqlite3_column_name(statement, $0)) }
                columns = names
                try body(unsafe SQLite.Connection.Row(self, statement: statement, columns: names))
                seen = true
                if first, readonly { return }

            case SQLITE_DONE:
                failed = false
                return

            default:
                throw ISO.`9075`.Error(failure(sql))
            }
        }
    }

    @unsafe
    private func prepare(
        _ sql: String
    ) throws(ISO.`9075`.Error) -> (statement: OpaquePointer, cached: Bool, footprint: SQLite.Footprint) {
        if let kept = unsafe statements[sql], unsafe sqlite3_stmt_busy(kept.pointer) == 0 {
            return unsafe (kept.pointer, true, kept.footprint)
        }
        pending = SQLite.Footprint()
        raised = nil
        defer { pending = SQLite.Footprint() }
        var prepared: OpaquePointer?
        var text = sql
        let (code, rest): (Int32, Bool) = text.withUTF8 { utf8 in
            unsafe utf8.withMemoryRebound(to: CChar.self) { characters in
                var tail: UnsafePointer<CChar>?
                let code = unsafe sqlite3_prepare_v3(
                    pointer,
                    characters.baseAddress,
                    Int32(characters.count),
                    UInt32(SQLITE_PREPARE_PERSISTENT),
                    &prepared,
                    &tail
                )
                var rest = false
                if let tail = unsafe tail, let start = characters.baseAddress {
                    let consumed = unsafe start.distance(to: tail)
                    rest = unsafe characters[consumed...].contains { !Self.isBlank($0) }
                }
                return (code, rest)
            }
        }
        guard code == SQLITE_OK else {
            unsafe sqlite3_finalize(prepared)
            throw ISO.`9075`.Error(failure(sql))
        }
        guard !rest else {
            unsafe sqlite3_finalize(prepared)
            throw ISO.`9075`.Error(
                SQLite.Error(extendedCode: .misuse, message: "more than one statement in one execution", statement: sql)
            )
        }
        guard let prepared = unsafe prepared else {
            return unsafe try prepare("SELECT 1 WHERE 0")
        }
        resolve(sql)
        if unsafe statements[sql] == nil {
            unsafe statements[sql] = Kept(pointer: prepared, footprint: pending)
            return unsafe (prepared, true, pending)
        }
        return unsafe (prepared, false, pending)
    }

    private static func isBlank(_ character: CChar) -> Bool {
        character == 0x20 || character == 0x09 || character == 0x0A || character == 0x0D || character == 0x3B
    }

    @unsafe
    static func value(_ statement: OpaquePointer, _ index: Int32) -> ISO.`9075`.Value {
        switch unsafe sqlite3_column_type(statement, index) {
        case SQLITE_INTEGER: .int(unsafe sqlite3_column_int64(statement, index))
        case SQLITE_FLOAT: .double(unsafe sqlite3_column_double(statement, index))

        case SQLITE_TEXT:
            .text(
                unsafe String(
                    decoding: UnsafeBufferPointer(
                        start: sqlite3_column_text(statement, index),
                        count: Int(sqlite3_column_bytes(statement, index))
                    ),
                    as: UTF8.self
                )
            )

        case SQLITE_BLOB:
            .blob(
                unsafe [Byte](
                    copying: UnsafeRawBufferPointer(
                        start: sqlite3_column_blob(statement, index),
                        count: Int(sqlite3_column_bytes(statement, index))
                    )
                )
            )

        default: .null
        }
    }
}

extension ISO.`9075`.Value {
    @unsafe
    fileprivate func bind(to statement: OpaquePointer, at index: Int32) throws(ISO.`9075`.Error) -> Int32 {
        switch self {
        case .null: return unsafe sqlite3_bind_null(statement, index)
        case .bool(let bool): return unsafe sqlite3_bind_int64(statement, index, bool ? 1 : 0)
        case .int(let int): return unsafe sqlite3_bind_int64(statement, index, int)
        case .double(let double): return unsafe sqlite3_bind_double(statement, index, double)
        case .text(let text), .decimal(let text): return unsafe text.bind(to: statement, at: index)

        case .timestamp(let instant):
            do throws(ISO.`9075`.Value.Failure) {
                return unsafe try ISO.`9075`.Literal.timestamp(instant).bind(to: statement, at: index)
            } catch {
                throw .binding(error)
            }

        case .uuid(let uuid): return unsafe String(uuid).lowercased().bind(to: statement, at: index)

        case .json(let bytes):
            return unsafe bytes.withUnsafeBytes { unsafe String(decoding: $0, as: UTF8.self) }.bind(to: statement, at: index)

        case .blob(let blob) where blob.isEmpty: return unsafe sqlite3_bind_zeroblob(statement, index, 0)

        case .blob(let blob):
            return blob.withUnsafeBytes {
                unsafe sqlite3_bind_blob(statement, index, $0.baseAddress, Int32($0.count), SQLITE_TRANSIENT)
            }

        case .array: throw .binding(ISO.`9075`.Value.Failure("SQLite has no array values"))
        case .invalid(let failure): throw .binding(failure)
        }
    }
}

extension String {
    @unsafe
    fileprivate func bind(to statement: OpaquePointer, at index: Int32) -> Int32 {
        var text = self
        return text.withUTF8 { utf8 in
            unsafe utf8.withMemoryRebound(to: CChar.self) {
                unsafe sqlite3_bind_text(statement, index, $0.baseAddress, Int32($0.count), SQLITE_TRANSIENT)
            }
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
