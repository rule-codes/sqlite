#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing

    @Table
    private struct Errand {
        let id: Int
        var title: String
    }

    @Table
    private struct Shortlist {
        var title: String
    }

    @Table
    private struct Story: SQLite.FTS5 {
        var title: String
        var body: String
    }

    extension Allocations {
        @Test
        func `a trigger is made`() {
            let operation = SQLite.Temporary.Trigger<Errand>.Operation.delete(forEachRow: { _ in #sql("SELECT 1", as: Void.self) })
            let trigger = Errand.trigger("errand_delete", after: operation)
            Self.record("SQL.Table.trigger(_:existing:after:fileID:line:column:)", expected: 0) {
                Benchmark.consume(Errand.trigger("errand_delete", after: operation))
            }
            Self.record("SQL.Table.trigger(_:existing:before:fileID:line:column:)", expected: 0) {
                Benchmark.consume(Errand.trigger("errand_delete", before: operation))
            }
            Self.record("SQL.Table.trigger(_:existing:insteadOf:fileID:line:column:)", expected: 0) {
                Benchmark.consume(Errand.trigger("errand_delete", insteadOf: operation))
            }
            Self.record("SQLite.Temporary.Trigger.Operation.fragment", expected: 18) { Benchmark.consume(operation.fragment) }
            Self.record("SQLite.Temporary.Trigger.drop(missing:)", expected: 9) { Benchmark.consume(trigger.drop(missing: .ignored)) }
            Self.record("SQLite.Temporary.Trigger.query", expected: 38) { Benchmark.consume(trigger.query) }
            Self.record("SQLite.Temporary.Trigger._New.name", expected: 0) { Benchmark.consume(SQLite.Temporary.Trigger<Errand>._New.name) }
            Self.record("SQLite.Temporary.Trigger._Old.name", expected: 0) { Benchmark.consume(SQLite.Temporary.Trigger<Errand>._Old.name) }
        }

        @Test
        func `a trigger runs for each row`() {
            Self.record("SQLite.Temporary.Trigger.Operation.insert(forEachRow:when:)", expected: 11) {
                Benchmark.consume(
                    SQLite.Temporary.Trigger<Errand>.Operation.insert(forEachRow: { _ in #sql("SELECT 1", as: Void.self) }, when: { $0.id.eq(1) })
                )
            }
            Self.record("SQLite.Temporary.Trigger.Operation.update(forEachRow:when:)", expected: 15) {
                Benchmark.consume(
                    SQLite.Temporary.Trigger<Errand>.Operation.update(forEachRow: { _, _ in #sql("SELECT 1", as: Void.self) }, when: { old, new in old.id.eq(new.id) })
                )
            }
            Self.record("SQLite.Temporary.Trigger.Operation.update(of:forEachRow:when:)", expected: 18) {
                Benchmark.consume(
                    SQLite.Temporary.Trigger<Errand>.Operation.update(of: { $0.title }, forEachRow: { _, _ in #sql("SELECT 1", as: Void.self) }, when: { old, new in old.id.eq(new.id) })
                )
            }
            Self.record("SQLite.Temporary.Trigger.Operation.delete(forEachRow:when:)", expected: 11) {
                Benchmark.consume(
                    SQLite.Temporary.Trigger<Errand>.Operation.delete(forEachRow: { _ in #sql("SELECT 1", as: Void.self) }, when: { $0.id.eq(1) })
                )
            }
        }

        @Test
        func `a view is made`() {
            let select = Errand.all.select { Shortlist.Columns(title: $0.title) }
            let view = Shortlist.view(as: select)
            Self.record("SQL.Table.view(existing:as:)", expected: 0) { Benchmark.consume(Shortlist.view(existing: .ignored, as: select)) }
            Self.record("SQLite.Temporary.View.drop(missing:)", expected: 7) { Benchmark.consume(view.drop(missing: .ignored)) }
            Self.record("SQLite.Temporary.View.query", expected: 35) { Benchmark.consume(view.query) }
        }

        @Test
        func `a write answers a conflict`() {
            let insert = Errand.insert()
            let update = Errand.update { $0.title = "b" }
            Self.record("SQL.Insert.or(_:)", expected: 1) { Benchmark.consume(insert.or(.ignore)) }
            Self.record("SQL.Update.or(_:)", expected: 1) { Benchmark.consume(update.or(.ignore)) }
        }

        @Test
        func `a full-text search is written`() {
            let columns = Story.columns
            let title = Story.columns.title
            let column = SQL.Search.Column(\Story.Definition.body)
            let group = SQL.Search.Query.Group(words: ["a", "b"])
            Self.record("SQL.Definition.bm25(_:)", expected: 53) { Benchmark.consume(columns.bm25([\.title: 10])) }
            Self.record("SQL.Definition.match(_:)", expected: 5) { Benchmark.consume(columns.match("sea")) }
            Self.record("SQL.Definition.rank", expected: 3) { Benchmark.consume(columns.rank) }
            Self.record("SQL.Columns.Expression.highlight(_:_:)", expected: 11) { Benchmark.consume(title.highlight("[", "]")) }
            Self.record("SQL.Columns.Expression.match(_:)", expected: 5) { Benchmark.consume(title.match("sea")) }
            Self.record("SQL.Columns.Expression.snippet(_:_:_:_:)", expected: 11) { Benchmark.consume(title.snippet("[", "]", "…", 2)) }
            Self.record("SQLite.Search.expression(_:_:)", expected: 2) { Benchmark.consume(SQLite.Search.expression(column, group)) }
        }

        @Test
        func `a pragma names its table`() {
            Self.record("SQLite.Pragma.Foreign.Key.List.primary", expected: 7) { Benchmark.consume(SQLite.Pragma.Foreign.Key.List<Errand>.primary) }
            Self.record("SQLite.Pragma.Index.List.primary", expected: 5) { Benchmark.consume(SQLite.Pragma.Index.List<Errand>.primary) }
            Self.record("SQLite.Pragma.Table.Info.primary", expected: 6) { Benchmark.consume(SQLite.Pragma.Table.Info<Errand>.primary) }
        }
    }
#endif
