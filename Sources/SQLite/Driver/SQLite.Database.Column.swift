public import ISO_9075_Call_Level_Interface
public import ISO_9075_Information_Schema
public import SQLite_SQL

extension SQLite.Database {
    public func schema() async throws(ISO.`9075`.Error) -> ISO.`9075`.Schema {
        let rows = try await read { (connection: borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> [Column] in
            try connection.fetchAll(
                #"""
                SELECT m."name", p."name", p."type", p."notnull", p."pk"
                FROM "sqlite_master" AS m JOIN pragma_table_info(m."name") AS p
                WHERE m."type" = 'table' AND m."name" NOT LIKE 'sqlite\_%' ESCAPE '\'
                ORDER BY m."name", p."cid"
                """#
            ) { row throws(ISO.`9075`.Error) -> Column in
                guard case .text(let table) = try row.value(at: 0), case .text(let name) = try row.value(at: 1),
                    case .int(let notNull) = try row.value(at: 3), case .int(let key) = try row.value(at: 4)
                else { throw .decoding("a table_info row") }
                let declared = if case .text(let text) = try row.value(at: 2) { text } else { "" }
                return Column(table: table, column: ISO.`9075`.Schema.Column(name: name, kind: Self.kind(declared), nullable: notNull == 0 && key == 0))
            }
        }
        var tables: [String: [ISO.`9075`.Schema.Column]] = [:]
        var order: [String] = []
        order.reserveCapacity(rows.count)
        for row in rows {
            if tables[row.table] == nil { order.append(row.table) }
            tables[row.table, default: []].append(row.column)
        }
        return ISO.`9075`.Schema(tables: order.map { ISO.`9075`.Schema.Table(name: $0, columns: tables[$0] ?? []) })
    }

    struct Column: Sendable {
        let table: String
        let column: ISO.`9075`.Schema.Column
    }

    static func kind(_ declared: String) -> ISO.`9075`.Value.Kind? {
        let type = declared.uppercased()
        if type.hasPrefix("BOOL") { return .bool }
        if type == "UUID" { return .uuid }
        if type.hasPrefix("TIMESTAMP") || type.hasPrefix("DATETIME") { return .timestamp }
        if type.hasPrefix("JSON") { return .json }
        if type.hasPrefix("NUMERIC") || type.hasPrefix("DECIMAL") { return .decimal }
        if type.contains("INT") { return .int }
        if type.contains("CHAR") || type.contains("CLOB") || type.contains("TEXT") { return .text }
        if type.contains("BLOB") || type.isEmpty { return .blob }
        if type.contains("REAL") || type.contains("FLOA") || type.contains("DOUB") { return .double }
        return nil
    }
}
