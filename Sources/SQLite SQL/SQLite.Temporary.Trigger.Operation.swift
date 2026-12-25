#if SQL
    public import ISO_9075_2
    public import SQL
    public import Time

    extension SQLite.Temporary.Trigger {
        @frozen public struct Operation: Sendable, SQL.Query.Expression {
            private let kind: Kind
            private let when: ISO.`9075`.`2`.Fragment?

            private init(
                kind: @autoclosure () -> Kind,
                when: @autoclosure () -> (any SQL.Query.Expression<Bool>)?
            ) {
                let (kind, when) = $_isCreatingTemporaryTrigger.withValue(true) {
                    (kind(), when()?.fragment)
                }
                self.kind = kind
                self.when = when
            }
        }
    }

    extension SQLite.Temporary.Trigger.Operation {
        public typealias QueryValue = ()

        public typealias Old = SQL.Aliased<On, SQLite.Temporary.Trigger<On>._Old>.Definition
        public typealias New = SQL.Aliased<On, SQLite.Temporary.Trigger<On>._New>.Definition

        public static func insert(
            @SQL.Query.Builder<_StatementClause>
            forEachRow perform: (_ new: New) -> [ISO.`9075`.`2`.Fragment],
            when condition: ((_ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            Self(
                kind: .insert(operations: perform(On.as(SQLite.Temporary.Trigger<On>._New.self).columns)),
                when: condition?(On.as(SQLite.Temporary.Trigger<On>._New.self).columns)
            )
        }

        @_disfavoredOverload
        public static func insert(
            touch updates: (inout SQL.Updates<On>) -> Void,
            when condition: ((_ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            insert(
                forEachRow: { new in
                    On
                        .where { $0.rowid.eq(new.rowid) }
                        .update { updates(&$0) }
                },
                when: condition
            )
        }

        @_disfavoredOverload
        public static func insert<D: _OptionalPromotable<Time.Instant?>>(
            touch dateColumn: KeyPath<On.Definition, SQL.Columns.Stored<On, D>>,
            when condition: ((_ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            insert(
                touch: dateColumn,
                date: SQL.Expression<D>(subsecDateTime()),
                when: condition
            )
        }

        @_disfavoredOverload
        public static func insert<D: _OptionalPromotable<Time.Instant?>>(
            touch dateColumn: KeyPath<On.Definition, SQL.Columns.Stored<On, D>>,
            date dateFunction: some SQL.Query.Expression<D>,
            when condition: ((_ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            insert(
                touch: { $0[dynamicMember: dateColumn] = dateFunction },
                when: condition
            )
        }

        public static func update(
            @SQL.Query.Builder<_StatementClause>
            forEachRow perform: (_ old: Old, _ new: New) -> [ISO.`9075`.`2`.Fragment],
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                of: { _ in },
                forEachRow: perform,
                when: condition
            )
        }

        public static func update<each Column: _TableColumnExpression>(
            of columns: (On.Definition) -> (repeat each Column),
            @SQL.Query.Builder<_StatementClause>
            forEachRow perform: (_ old: Old, _ new: New) -> [ISO.`9075`.`2`.Fragment],
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            Self(
                kind: .update(
                    operations: perform(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns, On.as(SQLite.Temporary.Trigger<On>._New.self).columns),
                    columnNames: {
                        let selected = (repeat each columns(On.columns))
                        var count = 0
                        for column in repeat each selected { count += column._names.count }
                        var columnNames: [String] = []
                        columnNames.reserveCapacity(count)
                        for column in repeat each selected {
                            columnNames.append(contentsOf: column._names)
                        }
                        return columnNames
                    }()
                ),
                when: condition?(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns, On.as(SQLite.Temporary.Trigger<On>._New.self).columns)
            )
        }

        @_disfavoredOverload
        public static func update(
            touch updates: (inout SQL.Updates<On>) -> Void,
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                forEachRow: { _, new in
                    On
                        .where { $0.rowid.eq(new.rowid) }
                        .update { updates(&$0) }
                },
                when: condition
            )
        }

        @_disfavoredOverload
        public static func update<D: _OptionalPromotable<Time.Instant?>>(
            touch dateColumn: KeyPath<On.Definition, SQL.Columns.Stored<On, D>>,
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                touch: dateColumn,
                date: SQL.Expression<D>(subsecDateTime()),
                when: condition
            )
        }

        @_disfavoredOverload
        public static func update<D: _OptionalPromotable<Time.Instant?>>(
            touch dateColumn: KeyPath<On.Definition, SQL.Columns.Stored<On, D>>,
            date dateFunction: some SQL.Query.Expression<D>,
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                touch: { $0[dynamicMember: dateColumn] = dateFunction },
                when: condition
            )
        }

        @_disfavoredOverload
        public static func update<each Column: _TableColumnExpression>(
            of columns: (On.Definition) -> (repeat each Column),
            touch updates: (inout SQL.Updates<On>) -> Void,
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                of: columns,
                forEachRow: { _, new in
                    On
                        .where { $0.rowid.eq(new.rowid) }
                        .update { updates(&$0) }
                },
                when: condition
            )
        }

        @_disfavoredOverload
        public static func update<each Column: _TableColumnExpression, D: _OptionalPromotable<Time.Instant?>>(
            of columns: (On.Definition) -> (repeat each Column),
            touch dateColumn: KeyPath<On.Definition, SQL.Columns.Stored<On, D>>,
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                of: columns,
                touch: dateColumn,
                date: SQL.Expression<D>(subsecDateTime()),
                when: condition
            )
        }

        @_disfavoredOverload
        public static func update<each Column: _TableColumnExpression, D: _OptionalPromotable<Time.Instant?>>(
            of columns: (On.Definition) -> (repeat each Column),
            touch dateColumn: KeyPath<On.Definition, SQL.Columns.Stored<On, D>>,
            date dateFunction: some SQL.Query.Expression<D>,
            when condition: ((_ old: Old, _ new: New) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            update(
                of: columns,
                touch: { $0[dynamicMember: dateColumn] = dateFunction },
                when: condition
            )
        }

        public static func delete(
            @SQL.Query.Builder<_StatementClause>
            forEachRow perform: (_ old: Old) -> [ISO.`9075`.`2`.Fragment],
            when condition: ((_ old: Old) -> any SQL.Query.Expression<Bool>)? = nil
        ) -> Self {
            Self(
                kind: .delete(operations: perform(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns)),
                when: condition?(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns)
            )
        }

        public var fragment: ISO.`9075`.`2`.Fragment {
            var query: ISO.`9075`.`2`.Fragment = ""
            let statements: [ISO.`9075`.`2`.Fragment]
            switch kind {
            case .insert(let begin):
                query.append("INSERT")
                statements = begin

            case .update(let begin, let columnNames):
                query.append("UPDATE")
                if !columnNames.isEmpty {
                    query.append(" OF ")
                    for (position, columnName) in columnNames.enumerated() {
                        if position > 0 { query.append(", ") }
                        query.append(ISO.`9075`.`2`.Fragment(quote: columnName))
                    }
                }
                statements = begin

            case .delete(let begin):
                query.append("DELETE")
                statements = begin
            }
            query.append(" ON \(On.self)\(.newline)FOR EACH ROW")
            if let when {
                query.append(" WHEN \(when)")
            }
            query.append(" BEGIN")
            for statement in statements {
                query.append("\(.newline)\(statement.indented());")
            }
            query.append("\(.newline)END")
            return query
        }

        var description: String {
            switch kind {
            case .insert: "after_insert"
            case .update: "after_update"
            case .delete: "after_delete"
            }
        }
    }
#endif
