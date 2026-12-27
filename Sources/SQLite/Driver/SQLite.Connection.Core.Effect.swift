#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite.Connection.Core {
        final class Effect: Sendable {
            let writes: Set<Write>

            let unreported: Set<String>

            let savepoint: Savepoint?

            init(writes: Set<Write> = [], unreported: Set<String> = [], savepoint: Savepoint? = nil) {
                self.writes = writes
                self.unreported = unreported
                self.savepoint = savepoint
            }
        }
    }

    extension SQLite.Connection.Core.Effect {
        func union(_ other: SQLite.Connection.Core.Effect?) -> SQLite.Connection.Core.Effect {
            guard let other else { return self }
            return SQLite.Connection.Core.Effect(
                writes: writes.union(other.writes),
                unreported: unreported.union(other.unreported),
                savepoint: other.savepoint ?? savepoint
            )
        }
    }

    extension SQLite.Connection.Core.Effect {
        @unsafe
        func resolved(_ sql: String, on connection: OpaquePointer) -> SQLite.Connection.Core.Effect {
            guard !writes.isEmpty else { return self }
            guard !sql.namesReplacePolicy, let replacing = unsafe Self.replacing(on: connection) else {
                return SQLite.Connection.Core.Effect(writes: writes, unreported: Set(writes.map(\.table.folded)), savepoint: savepoint)
            }
            let unreported = Set(
                writes.filter { write in
                    replacing.contains(write.table.folded)
                        || write.trigger.map { replacing.contains($0.folded) } ?? false
                        || write.column.map { unsafe Self.isRowID($0, of: write.table, on: connection) } ?? false
                }.map(\.table.folded)
            )
            return SQLite.Connection.Core.Effect(writes: writes, unreported: unreported, savepoint: savepoint)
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
            _ = unsafe sqlite3_prepare_v2(connection, sql, -1, &prepared, nil)
            var names: Set<String> = []
            while unsafe sqlite3_step(prepared) == SQLITE_ROW {
                if let name = unsafe text(0, of: prepared), let text = unsafe text(1, of: prepared), text.namesReplacePolicy {
                    names.insert(name.folded)
                }
            }
            let isRead = unsafe prepared != nil
            return unsafe sqlite3_finalize(prepared) == SQLITE_OK && isRead ? names : nil
        }

        @unsafe
        private static func text(_ column: Int32, of statement: OpaquePointer?) -> String? {
            unsafe sqlite3_column_text(statement, column).map { unsafe String(cString: $0) }
        }
    }
#endif
