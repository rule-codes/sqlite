#if SQL && Observation
    public import SQLite_SQL
    public import SQL

    extension SQLite.Observed {
        @MainActor
        @propertyWrapper
        @frozen public struct One<Value: Sendable> {
            public let projectedValue: SQLite.Observed.Store<Value>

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
                projectedValue.start(statement, absent: wrappedValue, database: SQLite.Database.Opening(database), scheduling: scheduler)
            }

            public init<Wrapped, QueryValue: SQL.Query.Representable>(
                wrappedValue: Wrapped? = nil,
                _ statement: some SQL::SQL.Statement<QueryValue>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Value == Wrapped?, Wrapped == QueryValue.QueryOutput {
                projectedValue = SQLite.Observed.Store(value: wrappedValue)
                projectedValue.start(statement, database: SQLite.Database.Opening(database), scheduling: scheduler)
            }
        }
    }

    extension SQLite.Observed.Store {
        package func start<QueryValue: SQL.Query.Representable>(
            _ statement: some SQL::SQL.Statement<QueryValue>,
            absent value: Value,
            database: SQLite.Database.Opening,
            scheduling scheduler: SQLite.Scheduler
        ) where Value == QueryValue.QueryOutput {
            start(Coalescing(base: Single<QueryValue>(query: statement.query), value: value), database: database, scheduling: scheduler)
        }

        package func start<Wrapped, QueryValue: SQL.Query.Representable>(
            _ statement: some SQL::SQL.Statement<QueryValue>,
            database: SQLite.Database.Opening,
            scheduling scheduler: SQLite.Scheduler
        ) where Value == Wrapped?, Wrapped == QueryValue.QueryOutput {
            start(Single<QueryValue>(query: statement.query), database: database, scheduling: scheduler)
        }
    }
#endif
