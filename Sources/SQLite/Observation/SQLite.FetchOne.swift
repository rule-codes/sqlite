public import SQLite_SQL

#if Observation
    public import SQL

    extension SQLite {
        @MainActor
        @propertyWrapper
        public struct FetchOne<Value: Sendable> {
            public let projectedValue: SQLite.FetchStore<Value>

            public var wrappedValue: Value { projectedValue.value }

            public init(wrappedValue: Value) {
                projectedValue = SQLite.FetchStore(value: wrappedValue)
            }

            public init<QueryValue: SQL.QueryRepresentable>(
                wrappedValue: Value,
                _ statement: some SQL::SQL.Statement<QueryValue>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Value == QueryValue.QueryOutput {
                projectedValue = SQLite.FetchStore(value: wrappedValue)
                projectedValue.start(
                    Coalescing(base: StatementValue<QueryValue>(query: statement.query), value: wrappedValue),
                    database: database,
                    scheduling: scheduler
                )
            }

            public init<Wrapped, QueryValue: SQL.QueryRepresentable>(
                wrappedValue: Wrapped? = nil,
                _ statement: some SQL::SQL.Statement<QueryValue>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Value == Wrapped?, Wrapped == QueryValue.QueryOutput {
                projectedValue = SQLite.FetchStore(value: wrappedValue)
                projectedValue.start(StatementValue<QueryValue>(query: statement.query), database: database, scheduling: scheduler)
            }
        }
    }
#endif
