public import ISO_9075_Foundation
public import SQL
public import Time

extension SQLite.Temporary.Trigger {
    public struct Operation: Sendable, SQL.QueryExpression {
        private let kind: Kind
        private let when: ISO.`9075`.Fragment?

        private init(
            kind: @autoclosure () -> Kind,
            when: @autoclosure () -> (any SQL.QueryExpression<Bool>)?
        ) {
            let (kind, when) = $_isCreatingTemporaryTrigger.withValue(true) {
                (kind(), when()?.queryFragment)
            }
            self.kind = kind
            self.when = when
        }
    }
}

extension SQLite.Temporary.Trigger.Operation {
    public typealias QueryValue = ()

    public typealias Old = SQL.TableAlias<On, SQLite.Temporary.Trigger<On>._Old>.TableColumns
    public typealias New = SQL.TableAlias<On, SQLite.Temporary.Trigger<On>._New>.TableColumns

    fileprivate enum Kind {
        case insert(operations: [ISO.`9075`.Fragment])
        case update(operations: [ISO.`9075`.Fragment], columnNames: [String])
        case delete(operations: [ISO.`9075`.Fragment])
    }

    public static func insert(
        @SQL.QueryFragmentBuilder<_StatementClause>
        forEachRow perform: (_ new: New) -> [ISO.`9075`.Fragment],
        when condition: ((_ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        Self(
            kind: .insert(operations: perform(On.as(SQLite.Temporary.Trigger<On>._New.self).columns)),
            when: condition?(On.as(SQLite.Temporary.Trigger<On>._New.self).columns)
        )
    }

    @_disfavoredOverload
    public static func insert(
        touch updates: (inout SQL.Updates<On>) -> Void,
        when condition: ((_ new: New) -> any SQL.QueryExpression<Bool>)? = nil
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
        touch dateColumn: KeyPath<On.TableColumns, SQL.TableColumn<On, D>>,
        when condition: ((_ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        insert(
            touch: dateColumn,
            date: SQL.Expression<D>(subsecDateTime()),
            when: condition
        )
    }

    @_disfavoredOverload
    public static func insert<D: _OptionalPromotable<Time.Instant?>>(
        touch dateColumn: KeyPath<On.TableColumns, SQL.TableColumn<On, D>>,
        date dateFunction: some SQL.QueryExpression<D>,
        when condition: ((_ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        insert(
            touch: { $0[dynamicMember: dateColumn] = dateFunction },
            when: condition
        )
    }

    public static func update(
        @SQL.QueryFragmentBuilder<_StatementClause>
        forEachRow perform: (_ old: Old, _ new: New) -> [ISO.`9075`.Fragment],
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        update(
            of: { _ in },
            forEachRow: perform,
            when: condition
        )
    }

    public static func update<each Column: _TableColumnExpression>(
        of columns: (On.TableColumns) -> (repeat each Column),
        @SQL.QueryFragmentBuilder<_StatementClause>
        forEachRow perform: (_ old: Old, _ new: New) -> [ISO.`9075`.Fragment],
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        Self(
            kind: .update(
                operations: perform(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns, On.as(SQLite.Temporary.Trigger<On>._New.self).columns),
                columnNames: {
                    var columnNames: [String] = []
                    for column in repeat each columns(On.columns) {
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
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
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
        touch dateColumn: KeyPath<On.TableColumns, SQL.TableColumn<On, D>>,
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        update(
            touch: dateColumn,
            date: SQL.Expression<D>(subsecDateTime()),
            when: condition
        )
    }

    @_disfavoredOverload
    public static func update<D: _OptionalPromotable<Time.Instant?>>(
        touch dateColumn: KeyPath<On.TableColumns, SQL.TableColumn<On, D>>,
        date dateFunction: some SQL.QueryExpression<D>,
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        update(
            touch: { $0[dynamicMember: dateColumn] = dateFunction },
            when: condition
        )
    }

    @_disfavoredOverload
    public static func update<each Column: _TableColumnExpression>(
        of columns: (On.TableColumns) -> (repeat each Column),
        touch updates: (inout SQL.Updates<On>) -> Void,
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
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
        of columns: (On.TableColumns) -> (repeat each Column),
        touch dateColumn: KeyPath<On.TableColumns, SQL.TableColumn<On, D>>,
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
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
        of columns: (On.TableColumns) -> (repeat each Column),
        touch dateColumn: KeyPath<On.TableColumns, SQL.TableColumn<On, D>>,
        date dateFunction: some SQL.QueryExpression<D>,
        when condition: ((_ old: Old, _ new: New) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        update(
            of: columns,
            touch: { $0[dynamicMember: dateColumn] = dateFunction },
            when: condition
        )
    }

    public static func delete(
        @SQL.QueryFragmentBuilder<_StatementClause>
        forEachRow perform: (_ old: Old) -> [ISO.`9075`.Fragment],
        when condition: ((_ old: Old) -> any SQL.QueryExpression<Bool>)? = nil
    ) -> Self {
        Self(
            kind: .delete(operations: perform(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns)),
            when: condition?(On.as(SQLite.Temporary.Trigger<On>._Old.self).columns)
        )
    }

    public var queryFragment: ISO.`9075`.Fragment {
        var query: ISO.`9075`.Fragment = ""
        let statements: [ISO.`9075`.Fragment]
        switch kind {
        case .insert(let begin):
            query.append("INSERT")
            statements = begin

        case .update(let begin, let columnNames):
            query.append("UPDATE")
            if !columnNames.isEmpty {
                query.append(
                    " OF \(columnNames.map { ISO.`9075`.Fragment(quote: $0) }.joined(separator: ", "))"
                )
            }
            statements = begin

        case .delete(let begin):
            query.append("DELETE")
            statements = begin
        }
        query.append(" ON \(On.self)\(.newlineOrSpace)FOR EACH ROW")
        if let when {
            query.append(" WHEN \(when)")
        }
        query.append(" BEGIN")
        for statement in statements {
            query.append("\(.newlineOrSpace)\(statement.indented());")
        }
        query.append("\(.newlineOrSpace)END")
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
