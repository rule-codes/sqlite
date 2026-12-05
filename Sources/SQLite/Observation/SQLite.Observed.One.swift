#if Observation
    public import SQLite_SQL
    public import SQL

    extension SQLite.Observed {
        /// The first row of a statement, kept up to date, as a property wrapper.
        @MainActor
        @propertyWrapper
        public struct One<Value: Sendable> {
            // swift-linter:disable:next compound identifier
            // REASON: Swift names the storage of a property wrapper `wrappedValue` and its projection `projectedValue`.
            public let projectedValue: SQLite.Observed.Store<Value>

            // swift-linter:disable:next compound identifier
            // REASON: Swift names the storage of a property wrapper `wrappedValue` and its projection `projectedValue`.
            public var wrappedValue: Value { projectedValue.value }

            public init(wrappedValue: Value) {
                projectedValue = SQLite.Observed.Store(value: wrappedValue)
            }

            public init<QueryValue: SQL.Query.Representable>(
                wrappedValue: Value,
                _ statement: some SQL::SQL.Statement<QueryValue>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Value == QueryValue.QueryOutput {
                projectedValue = SQLite.Observed.Store(value: wrappedValue)
                projectedValue.start(
                    Coalescing(base: Single<QueryValue>(query: statement.query), value: wrappedValue),
                    database: database,
                    scheduling: scheduler
                )
            }

            public init<Wrapped, QueryValue: SQL.Query.Representable>(
                wrappedValue: Wrapped? = nil,
                _ statement: some SQL::SQL.Statement<QueryValue>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Value == Wrapped?, Wrapped == QueryValue.QueryOutput {
                projectedValue = SQLite.Observed.Store(value: wrappedValue)
                projectedValue.start(Single<QueryValue>(query: statement.query), database: database, scheduling: scheduler)
            }
        }
    }
#endif
