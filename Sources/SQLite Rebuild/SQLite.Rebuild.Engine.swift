#if SQL
    internal import ISO_9075_2
    internal import ISO_9075_3
    internal import Ordinal
    internal import SQL
    internal import SQLite
    internal import SQLite_Handle_Error
    internal import SQLite_SQL

    extension SQLite.Rebuild {
        enum Engine {}
    }

    extension SQLite.Rebuild.Engine {
        static func replace(_ db: borrowing SQLite.Connection, _ rebuilds: [SQLite.Rebuild]) throws(SQLite.Rebuild.Error) {
            var plans: [SQLite.Rebuild.Plan] = []
            plans.reserveCapacity(rebuilds.count)
            for rebuild in rebuilds { plans.append(try plan(db, rebuild)) }
            let broken = try dangling(db)
            let compiled = try probes(db).filter { probe throws(SQLite.Rebuild.Error) in try refusal(db, of: probe) == nil }

            var shapes: [SQLite.Rebuild.Shape] = []
            shapes.reserveCapacity(plans.count)
            for plan in plans { shapes.append(try create(db, plan)) }

            let legacy = try number(db, "PRAGMA legacy_alter_table")
            defer {
                do throws(SQLite.Rebuild.Error) { try run(db, "PRAGMA legacy_alter_table = \(raw: legacy)") } catch {}
            }
            try run(db, "PRAGMA legacy_alter_table = 0")
            try refuseRemoved(db, plans, shapes)
            try run(db, "PRAGMA legacy_alter_table = 1")
            for (plan, shape) in zip(plans, shapes) { try move(db, plan, to: shape) }

            for plan in plans {
                for saved in plan.saved {
                    do throws(SQLite.Rebuild.Error) {
                        try run(db, ISO.`9075`.`2`.Fragment(saved.statement))
                    } catch {
                        throw .unfit(saved.object, name: saved.name, reason: error.description)
                    }
                }
            }
            for probe in compiled {
                if let reason = try refusal(db, of: probe) { throw try unfit(db, probe, reason: reason) }
            }
            if let row = try dangling(db).subtracting(broken).first, case .text(let table) = row[0], case .text(let parent) = row[2] {
                throw .foreignKeyViolation(table: table, parent: parent)
            }
        }
    }

    extension SQLite.Rebuild.Engine {
        static func plan(_ db: borrowing SQLite.Connection, _ rebuild: SQLite.Rebuild) throws(SQLite.Rebuild.Error) -> SQLite.Rebuild.Plan {
            let found = try rows(
                db,
                "SELECT \"type\", \"name\" FROM pragma_table_list WHERE \"schema\" = 'main' AND \"name\" = \(text: rebuild.table) COLLATE NOCASE",
                width: 2
            )
            guard let row = found.first, case .text(let type) = row[0], case .text(let table) = row[1] else {
                throw .tableNotFound(rebuild.table)
            }
            guard type == "table" else { throw .virtualTable(table) }

            var counter: Int64?
            if try number(db, "SELECT count(*) FROM main.sqlite_schema WHERE \"name\" = 'sqlite_sequence'") > 0 {
                if case .int(let value)? = try rows(db, "SELECT \"seq\" FROM main.sqlite_sequence WHERE \"name\" = \(text: table)", width: 1).first?[0] {
                    counter = value
                }
            }

            var saved: [SQLite.Rebuild.Saved] = []
            for schema in ["main", "temp"] {
                let objects = try rows(
                    db,
                    """
                    SELECT "type", "name", "sql" FROM \(raw: schema).sqlite_schema \
                    WHERE "tbl_name" = \(text: table) COLLATE NOCASE AND "type" IN ('index', 'trigger') AND "sql" IS NOT NULL \
                    ORDER BY "rowid"
                    """,
                    width: 3
                )
                for row in objects {
                    guard case .text(let type) = row[0], case .text(let name) = row[1], case .text(var statement) = row[2],
                        let object = SQLite.Rebuild.Object(rawValue: type)
                    else { continue }
                    if schema == "temp", statement.hasPrefix("CREATE TRIGGER") {
                        statement = "CREATE TEMP" + statement.dropFirst("CREATE".count)
                    }
                    saved.append(SQLite.Rebuild.Saved(object: object, name: name, statement: statement))
                }
            }
            return SQLite.Rebuild.Plan(rebuild: rebuild, table: table, old: try shape(db, of: table), counter: counter, saved: saved)
        }

        static func shape(_ db: borrowing SQLite.Connection, of table: String) throws(SQLite.Rebuild.Error) -> SQLite.Rebuild.Shape {
            let columns = try rows(db, "SELECT \"name\", \"type\", \"pk\", \"hidden\" FROM pragma_table_xinfo(\(text: table), 'main')", width: 4)
                .compactMap { row -> SQLite.Rebuild.Column? in
                    guard case .text(let name) = row[0], case .int(let key) = row[2], case .int(let hidden) = row[3] else { return nil }
                    let type = if case .text(let type) = row[1] { type } else { "" }
                    return SQLite.Rebuild.Column(name: name, type: type, key: key > 0, generated: hidden != 0)
                }
            let withoutRowID = try number(db, "SELECT \"wr\" FROM pragma_table_list WHERE \"schema\" = 'main' AND \"name\" = \(text: table)") != 0
            let keys = columns.filter(\.key)
            var alias: String?
            if !withoutRowID, keys.count == 1, keys[0].type.folded == "integer",
                try number(db, "SELECT count(*) FROM pragma_index_list(\(text: table), 'main') WHERE \"origin\" = 'pk'") == 0
            {
                alias = keys[0].name
            }
            return SQLite.Rebuild.Shape(columns: columns, withoutRowID: withoutRowID, alias: alias)
        }

        static func create(_ db: borrowing SQLite.Connection, _ plan: SQLite.Rebuild.Plan) throws(SQLite.Rebuild.Error) -> SQLite.Rebuild.Shape {
            let rebuild = plan.rebuild
            var statement: ISO.`9075`.`2`.Fragment = "CREATE TABLE main.\(quote: plan.temporary)"
            if case .sql(let first)? = rebuild.definition.segments.first, first.first?.isWhitespace != true { statement += " " }
            statement += rebuild.definition
            try run(db, statement)
            let shape = try shape(db, of: plan.temporary)

            for name in rebuild.filling.keys.sorted() {
                guard let column = shape.column(name) else { throw .unknownColumn(table: plan.table, column: name) }
                if column.generated { throw .generatedColumn(table: plan.table, column: name) }
            }
            let dropping = Set(rebuild.dropping.map(\.folded))
            for name in rebuild.dropping where plan.old.column(name) == nil || shape.column(name) != nil {
                throw .unknownColumn(table: plan.table, column: name)
            }
            for column in plan.old.columns where !column.generated {
                guard let new = shape.column(column.name) else {
                    if dropping.contains(column.name.folded) { continue }
                    throw .unplacedColumn(table: plan.table, column: column.name)
                }
                if new.generated, try number(db, "SELECT count(*) FROM main.\(quote: plan.table)") > 0 {
                    throw .storedValues(table: plan.table, column: column.name)
                }
            }
            if plan.counter != nil {
                let sql = try rows(db, "SELECT \"sql\" FROM main.sqlite_schema WHERE \"type\" = 'table' AND \"name\" = \(text: plan.temporary)", width: 1)
                guard case .text(let sql)? = sql.first?[0], sql.saysAutoincrement else { throw .counter(plan.table) }
            }
            return shape
        }

        static func refuseRemoved(
            _ db: borrowing SQLite.Connection,
            _ plans: [SQLite.Rebuild.Plan],
            _ shapes: [SQLite.Rebuild.Shape]
        ) throws(SQLite.Rebuild.Error) {
            var removed: [(table: String, column: String)] = []
            for (plan, shape) in zip(plans, shapes) {
                let names = shape.names
                for column in plan.old.columns where !names.contains(column.name.folded) {
                    removed.append((plan.table, column.name))
                }
            }
            guard !removed.isEmpty else { return }
            let rebuilt = Set(plans.map(\.table.folded))
            var refusal: SQLite.Rebuild.Error?
            do throws(ISO.`9075`.`3`.Failure<SQLite.Rebuild.Error>) {
                try db.savepoint { () throws(SQLite.Rebuild.Error) -> SQL.Completion in
                    for (index, column) in removed.enumerated() {
                        try run(db, "ALTER TABLE main.\(quote: column.table) RENAME COLUMN \(quote: column.column) TO \(quote: "rebuild_removed_\(index)_")")
                    }
                    let named = try rows(
                        db,
                        """
                        SELECT "type", "name", "sql" FROM main.sqlite_schema WHERE instr("sql", 'rebuild_removed_') \
                        UNION ALL SELECT "type", "name", "sql" FROM temp.sqlite_schema WHERE instr("sql", 'rebuild_removed_')
                        """,
                        width: 3
                    )
                    for row in named {
                        guard case .text(let type) = row[0], case .text(let name) = row[1], case .text(let sql) = row[2],
                            let object = SQLite.Rebuild.Object(rawValue: type),
                            !(object == .table && rebuilt.contains(name.folded))
                        else { continue }
                        let column = removed.indices.first { sql.contains("rebuild_removed_\($0)_") }
                        let reason = column.map { "it names the column '\(removed[$0].column)' of '\(removed[$0].table)', which goes." }
                        refusal = .unfit(object, name: name, reason: reason ?? "it names a column that goes.")
                        break
                    }
                    return .rollback
                }
            } catch {
                switch error {
                case .database(let error): throw .database(SQLite.Error(error))
                case .body(let error): throw error
                }
            }
            if let refusal { throw refusal }
        }

        static func move(_ db: borrowing SQLite.Connection, _ plan: SQLite.Rebuild.Plan, to shape: SQLite.Rebuild.Shape) throws(SQLite.Rebuild.Error) {
            let filling = Dictionary(plan.rebuild.filling.map { ($0.key.folded, $0.value) }) { first, _ in first }
            var columns: [ISO.`9075`.`2`.Fragment] = []
            var values: [ISO.`9075`.`2`.Fragment] = []
            for column in shape.columns where !column.generated {
                if let value = filling[column.name.folded] {
                    values.append(value)
                } else if let old = plan.old.column(column.name) {
                    values.append(ISO.`9075`.`2`.Fragment(quote: old.name))
                } else {
                    continue
                }
                columns.append(ISO.`9075`.`2`.Fragment(quote: column.name))
            }

            if !plan.old.withoutRowID {
                if shape.withoutRowID {
                    guard let alias = plan.old.alias, shape.column(alias) != nil, filling[alias.folded] == nil else {
                        throw .rowIDs(plan.table)
                    }
                } else {
                    guard let old = plan.old.rowID, let new = shape.rowID else { throw .rowIDs(plan.table) }
                    if let alias = shape.alias, let value = filling[alias.folded] ?? plan.old.column(alias).map({ ISO.`9075`.`2`.Fragment(quote: $0.name) }) {
                        let changed = try number(
                            db,
                            "SELECT count(*) FROM main.\(quote: plan.table) WHERE (\(value)) IS NOT \(quote: old)"
                        )
                        guard changed == 0 else { throw .rowIDs(plan.table) }
                    } else {
                        columns.append(ISO.`9075`.`2`.Fragment(quote: new))
                        values.append(ISO.`9075`.`2`.Fragment(quote: old))
                    }
                }
            }

            let before = try number(db, "SELECT count(*) FROM main.\(quote: plan.table)")
            var insert: ISO.`9075`.`2`.Fragment = """
                INSERT INTO main.\(quote: plan.temporary) (\(columns.joined(separator: ", "))) \
                SELECT \(values.joined(separator: ", ")) FROM main.\(quote: plan.table)
                """
            if !plan.old.withoutRowID, let rowID = plan.old.rowID { insert += " ORDER BY \(quote: rowID)" }
            try run(db, insert)
            let lost = try before - number(db, "SELECT count(*) FROM main.\(quote: plan.temporary)")
            guard lost == 0 else { throw .lostRows(table: plan.table, count: Int(lost)) }

            try run(db, "DROP TABLE main.\(quote: plan.table)")
            try run(db, "ALTER TABLE main.\(quote: plan.temporary) RENAME TO \(quote: plan.table)")

            guard let counter = plan.counter else { return }
            let value = ISO.`9075`.`2`.Fragment(String(counter))
            try run(db, "UPDATE main.sqlite_sequence SET \"seq\" = max(\"seq\", \(value)) WHERE \"name\" = \(text: plan.table)")
            try run(
                db,
                """
                INSERT INTO main.sqlite_sequence ("name", "seq") SELECT \(text: plan.table), \(value) \
                WHERE NOT EXISTS (SELECT 1 FROM main.sqlite_sequence WHERE "name" = \(text: plan.table))
                """
            )
        }
    }

    extension SQLite.Rebuild.Engine {
        static func dangling(_ db: borrowing SQLite.Connection) throws(SQLite.Rebuild.Error) -> Set<[ISO.`9075`.`2`.Value]> {
            Set(try rows(db, "SELECT \"table\", \"rowid\", \"parent\", \"fkid\" FROM pragma_foreign_key_check", width: 4))
        }

        static func probes(_ db: borrowing SQLite.Connection) throws(SQLite.Rebuild.Error) -> [SQLite.Rebuild.Probe] {
            let found = try rows(
                db,
                """
                SELECT "type", "tbl_name" FROM main.sqlite_schema WHERE "type" IN ('view', 'trigger') \
                UNION SELECT "type", "tbl_name" FROM temp.sqlite_schema WHERE "type" IN ('view', 'trigger')
                """,
                width: 2
            )
            var probes: Set<SQLite.Rebuild.Probe> = []
            for row in found {
                guard case .text(let type) = row[0], case .text(let name) = row[1] else { continue }
                if type == "view" {
                    probes.insert(SQLite.Rebuild.Probe(name: name, operation: .select))
                } else {
                    probes.insert(SQLite.Rebuild.Probe(name: name, operation: .insert))
                    probes.insert(SQLite.Rebuild.Probe(name: name, operation: .update))
                    probes.insert(SQLite.Rebuild.Probe(name: name, operation: .delete))
                }
            }
            return Array(probes)
        }

        static func refusal(_ db: borrowing SQLite.Connection, of probe: SQLite.Rebuild.Probe) throws(SQLite.Rebuild.Error) -> String? {
            let name = ISO.`9075`.`2`.Fragment(quote: probe.name)
            let statement: ISO.`9075`.`2`.Fragment
            switch probe.operation {
            case .select: statement = "EXPLAIN SELECT * FROM \(name)"
            case .insert: statement = "EXPLAIN INSERT INTO \(name) DEFAULT VALUES"
            case .delete: statement = "EXPLAIN DELETE FROM \(name)"

            case .update:
                let columns: [ISO.`9075`.`2`.Fragment]
                do throws(SQLite.Rebuild.Error) {
                    columns = try rows(db, "SELECT \"name\" FROM pragma_table_xinfo(\(text: probe.name)) WHERE \"hidden\" = 0", width: 1)
                        .compactMap { row in
                            guard case .text(let column) = row[0] else { return nil }
                            return "\(quote: column) = \(quote: column)"
                        }
                } catch {
                    return error.description
                }
                statement = "EXPLAIN UPDATE \(name) SET \(columns.joined(separator: ", "))"
            }
            do throws(ISO.`9075`.`3`.Error) {
                _ = try db.fetchAll(statement) { _ in () }
                return nil
            } catch {
                return SQLite.Error(error).message ?? "\(error)"
            }
        }

        static func unfit(_ db: borrowing SQLite.Connection, _ probe: SQLite.Rebuild.Probe, reason: String) throws(SQLite.Rebuild.Error) -> SQLite.Rebuild.Error {
            let triggers = try rows(
                db,
                """
                SELECT 'main', "name" FROM main.sqlite_schema WHERE "type" = 'trigger' \
                UNION ALL SELECT 'temp', "name" FROM temp.sqlite_schema WHERE "type" = 'trigger'
                """,
                width: 2
            )
            for row in triggers {
                guard case .text(let schema) = row[0], case .text(let name) = row[1] else { continue }
                var cause = false
                do throws(ISO.`9075`.`3`.Failure<SQLite.Rebuild.Error>) {
                    try db.savepoint { () throws(SQLite.Rebuild.Error) -> SQL.Completion in
                        try run(db, "DROP TRIGGER \(raw: schema).\(quote: name)")
                        cause = try refusal(db, of: probe) == nil
                        return .rollback
                    }
                } catch {
                    switch error {
                    case .database(let error): throw .database(SQLite.Error(error))
                    case .body(let error): throw error
                    }
                }
                if cause { return .unfit(.trigger, name: name, reason: reason) }
            }
            return .unfit(probe.operation == .select ? .view : .table, name: probe.name, reason: reason)
        }
    }

    extension SQLite.Rebuild.Engine {
        static func run(_ db: borrowing SQLite.Connection, _ statement: ISO.`9075`.`2`.Fragment) throws(SQLite.Rebuild.Error) {
            do throws(ISO.`9075`.`3`.Error) {
                _ = try db.execute(statement)
            } catch {
                throw .database(SQLite.Error(error))
            }
        }

        static func rows(
            _ db: borrowing SQLite.Connection,
            _ statement: ISO.`9075`.`2`.Fragment,
            width: Int
        ) throws(SQLite.Rebuild.Error) -> [[ISO.`9075`.`2`.Value]] {
            do throws(ISO.`9075`.`3`.Error) {
                return try db.fetchAll(statement) { row throws(ISO.`9075`.`3`.Error) -> [ISO.`9075`.`2`.Value] in
                    var values: [ISO.`9075`.`2`.Value] = []
                    values.reserveCapacity(width)
                    for index in 0..<width { values.append(try row.value(at: Ordinal(UInt(index)))) }
                    return values
                }
            } catch {
                throw .database(SQLite.Error(error))
            }
        }

        static func number(_ db: borrowing SQLite.Connection, _ statement: ISO.`9075`.`2`.Fragment) throws(SQLite.Rebuild.Error) -> Int64 {
            guard case .int(let number)? = try rows(db, statement, width: 1).first?[0] else { return 0 }
            return number
        }
    }
#endif
