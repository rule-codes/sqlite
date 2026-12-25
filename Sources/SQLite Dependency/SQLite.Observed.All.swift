#if SQL && Observation && Dependencies
    public import SQLite
    public import SQLite_SQL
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
            @SQL.Sectioning<String?>.Builder sectionBy sectioning: (Element.Definition) -> SQL.Sectioning<String?>,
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
            @SQL.Sectioning<String?>.Builder sectionBy sectioning: (Element.Definition) -> SQL.Sectioning<String?>,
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
            @SQL.Sectioning<String?>.Builder sectionBy sectioning: (From.Definition) -> SQL.Sectioning<String?>,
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
#endif
