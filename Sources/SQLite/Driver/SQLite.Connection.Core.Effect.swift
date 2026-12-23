internal import SQLite_SQL
internal import SQLite_Shims

extension SQLite.Connection.Core {
    struct Effect: Sendable {
        var writes: Set<Write> = []

        var unreported: Set<String> = []

        var savepoint: Savepoint?
    }
}

extension SQLite.Connection.Core.Effect {
    mutating func formUnion(_ other: Self) {
        writes.formUnion(other.writes)
        unreported.formUnion(other.unreported)
        savepoint = other.savepoint ?? savepoint
    }
}

extension SQLite.Connection.Core.Effect {
    @unsafe
    mutating func resolve(_ sql: String, on connection: OpaquePointer) {
        guard !writes.isEmpty else { return }
        guard !sql.namesReplacePolicy, let replacing = unsafe Self.replacing(on: connection) else {
            unreported = Set(writes.map(\.table.folded))
            return
        }
        unreported = Set(
            writes.filter { write in
                replacing.contains(write.table.folded)
                    || write.trigger.map { replacing.contains($0.folded) } ?? false
                    || write.column.map { unsafe Self.isRowID($0, of: write.table, on: connection) } ?? false
            }.map(\.table.folded)
        )
    }

    @unsafe
    private static func isRowID(_ column: String, of table: String, on connection: OpaquePointer) -> Bool {
        var type: UnsafePointer<CChar>?
        var key: Int32 = 0
        let code = unsafe sqlite3_table_column_metadata(connection, "main", table, column, &type, nil, nil, &key, nil)
        guard code == SQLITE_OK, key != 0, let type = unsafe type else { return false }
        return unsafe String(cString: type).folded == "integer"
    }

    @unsafe
    private static func replacing(on connection: OpaquePointer) -> Set<String>? {
        let sql = """
            SELECT name, sql FROM sqlite_master WHERE instr(lower(sql), 'replace')
            UNION ALL SELECT name, sql FROM sqlite_temp_master WHERE instr(lower(sql), 'replace')
            """
        var prepared: OpaquePointer?
        defer { unsafe sqlite3_finalize(prepared) }
        guard unsafe sqlite3_prepare_v2(connection, sql, -1, &prepared, nil) == SQLITE_OK else { return nil }
        var names: Set<String> = []
        while true {
            switch unsafe sqlite3_step(prepared) {
            case SQLITE_ROW:
                guard let name = unsafe sqlite3_column_text(prepared, 0), let text = unsafe sqlite3_column_text(prepared, 1) else { continue }
                if unsafe String(cString: text).namesReplacePolicy { names.insert(unsafe String(cString: name).folded) }

            case SQLITE_DONE: return names
            default: return nil
            }
        }
    }
}
