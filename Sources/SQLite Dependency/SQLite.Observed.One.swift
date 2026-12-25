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
            guard let database = SQLite.Database.configured else {
                self.init(wrappedValue: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, statement, database: database, scheduling: scheduler)
        }

        public init<Wrapped, QueryValue: SQL.Query.Representable>(
            wrappedValue: Wrapped? = nil,
            _ statement: some SQL::SQL.Statement<QueryValue>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Value == Wrapped?, Wrapped == QueryValue.QueryOutput {
            guard let database = SQLite.Database.configured else {
                self.init(wrappedValue: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, statement, database: database, scheduling: scheduler)
        }
    }
#endif
