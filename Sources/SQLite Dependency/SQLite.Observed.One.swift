#if SQL && Observation && Dependencies
    public import SQLite
    public import SQLite_SQL
    public import SQL

    extension SQLite.Observed.One {
        public init<QueryValue: SQL.Query.Representable>(
            wrappedValue: Value,
            _ statement: some SQL::SQL.Statement<QueryValue>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Value == QueryValue.QueryOutput {
            self.init(wrappedValue: wrappedValue)
            projectedValue.start(statement, absent: wrappedValue, database: .configured, scheduling: scheduler)
        }

        public init<Wrapped, QueryValue: SQL.Query.Representable>(
            wrappedValue: Wrapped? = nil,
            _ statement: some SQL::SQL.Statement<QueryValue>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Value == Wrapped?, Wrapped == QueryValue.QueryOutput {
            self.init(wrappedValue: wrappedValue)
            projectedValue.start(statement, database: .configured, scheduling: scheduler)
        }
    }
#endif
