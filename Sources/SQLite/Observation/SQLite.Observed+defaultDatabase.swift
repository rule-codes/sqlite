#if Observation && Dependencies
    public import SQLite_SQL
    import ISO_9075_Call_Level_Interface
    public import SQL

    extension SQLite.Observed.All {
        public init<QueryValue: SQL.Query.Representable>(
            wrappedValue: [Element] = [],
            _ statement: some SQL::SQL.Statement<QueryValue>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Element == QueryValue.QueryOutput {
            guard let database = SQLite.Database.configured else {
                self.init(unstarted: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, statement, database: database, scheduling: scheduler)
        }

        public init(wrappedValue: [Element] = []) where Element: SQL::SQL.Table, Element.QueryOutput == Element {
            self.init(wrappedValue: wrappedValue, scheduling: .immediate)
        }

        public init(
            wrappedValue: [Element] = [],
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Element: SQL::SQL.Table, Element.QueryOutput == Element {
            guard let database = SQLite.Database.configured else {
                self.init(unstarted: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, database: database, scheduling: scheduler)
        }

        public init(
            wrappedValue: [Element] = [],
            @SQLite.Sectioning<String?>.Builder sectionBy sectioning: (Element.Definition) -> SQLite.Sectioning<String?>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Element: SQL::SQL.Table, Element.QueryOutput == Element {
            guard let database = SQLite.Database.configured else {
                self.init(unstarted: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, sectionBy: sectioning, database: database, scheduling: scheduler)
        }

        public init<S: SQL.Query.Select>(
            wrappedValue: [Element] = [],
            _ statement: S,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where S.QueryValue == (), S.From == Element, S.Joins == (), Element.QueryOutput == Element {
            guard let database = SQLite.Database.configured else {
                self.init(unstarted: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, statement, database: database, scheduling: scheduler)
        }

        public init<S: SQL.Query.Select>(
            wrappedValue: [Element] = [],
            _ statement: S,
            @SQLite.Sectioning<String?>.Builder sectionBy sectioning: (Element.Definition) -> SQLite.Sectioning<String?>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where S.QueryValue == (), S.From == Element, S.Joins == (), Element.QueryOutput == Element {
            guard let database = SQLite.Database.configured else {
                self.init(unstarted: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, statement, sectionBy: sectioning, database: database, scheduling: scheduler)
        }

        public init<QueryValue: SQL.Query.Representable, From: SQL::SQL.Table>(
            wrappedValue: [Element] = [],
            _ statement: SQL.Select<QueryValue, From, ()>,
            @SQLite.Sectioning<String?>.Builder sectionBy sectioning: (From.Definition) -> SQLite.Sectioning<String?>,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Element == QueryValue.QueryOutput {
            guard let database = SQLite.Database.configured else {
                self.init(unstarted: wrappedValue)
                projectedValue.fail(.connection(SQLite.Database.unconfiguredMessage))
                return
            }
            self.init(wrappedValue: wrappedValue, statement, sectionBy: sectioning, database: database, scheduling: scheduler)
        }
    }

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
