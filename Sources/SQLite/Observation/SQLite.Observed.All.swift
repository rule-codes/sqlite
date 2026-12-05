#if Observation
    public import SQLite_SQL
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension SQLite.Observed {
        /// Every row of a statement, kept up to date, as a property wrapper.
        @MainActor
        @propertyWrapper
        public struct All<Element: Sendable> {
            // swift-linter:disable:next compound identifier
            // REASON: Swift names the storage of a property wrapper `wrappedValue` and its projection `projectedValue`.
            public let projectedValue: SQLite.Observed.Store<SQLite.Sections<Element, String?>>

            // swift-linter:disable:next compound identifier
            // REASON: Swift names the storage of a property wrapper `wrappedValue` and its projection `projectedValue`.
            public var wrappedValue: [Element] { projectedValue.value.elements }

            public init(wrappedValue: [Element] = []) {
                projectedValue = SQLite.Observed.Store(value: SQLite.Sections(elements: wrappedValue, sectionName: nil))
            }

            public init<QueryValue: SQL.QueryRepresentable>(
                wrappedValue: [Element] = [],
                _ statement: some SQL::SQL.Statement<QueryValue>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Element == QueryValue.QueryOutput {
                self.init(wrappedValue: wrappedValue)
                projectedValue.start(statement, database: database, scheduling: scheduler)
            }

            public init(
                wrappedValue: [Element] = [],
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Element: SQL::SQL.Table, Element.QueryOutput == Element {
                self.init(wrappedValue: wrappedValue)
                let statement: SQL.Select<Element, Element, ()> = Element.all.selectStar()
                projectedValue.start(statement, database: database, scheduling: scheduler)
            }

            public init(
                wrappedValue: [Element] = [],
                @SQLite.Sectioning<String?>.Builder sectionBy sectioning: (Element.TableColumns) -> SQLite.Sectioning<String?>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Element: SQL::SQL.Table, Element.QueryOutput == Element {
                self.init(wrappedValue: wrappedValue)
                projectedValue.start(
                    Element.all.asSelect(),
                    sectionBy: sectioning(Element.columns),
                    database: database,
                    scheduling: scheduler
                )
            }

            public init<S: SQL.SelectStatement>(
                wrappedValue: [Element] = [],
                _ statement: S,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where S.QueryValue == (), S.From == Element, S.Joins == (), Element.QueryOutput == Element {
                self.init(wrappedValue: wrappedValue)
                let statement: SQL.Select<Element, Element, ()> = statement.selectStar()
                projectedValue.start(statement, database: database, scheduling: scheduler)
            }

            public init<S: SQL.SelectStatement>(
                wrappedValue: [Element] = [],
                _ statement: S,
                @SQLite.Sectioning<String?>.Builder sectionBy sectioning: (Element.TableColumns) -> SQLite.Sectioning<String?>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where S.QueryValue == (), S.From == Element, S.Joins == (), Element.QueryOutput == Element {
                self.init(wrappedValue: wrappedValue)
                projectedValue.start(
                    statement.asSelect(),
                    sectionBy: sectioning(Element.columns),
                    database: database,
                    scheduling: scheduler
                )
            }

            public init<QueryValue: SQL.QueryRepresentable, From: SQL::SQL.Table>(
                wrappedValue: [Element] = [],
                _ statement: SQL.Select<QueryValue, From, ()>,
                @SQLite.Sectioning<String?>.Builder sectionBy sectioning: (From.TableColumns) -> SQLite.Sectioning<String?>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) where Element == QueryValue.QueryOutput {
                self.init(wrappedValue: wrappedValue)
                projectedValue.start(statement, sectionBy: sectioning(From.columns), database: database, scheduling: scheduler)
            }
        }
    }

    extension SQLite.Observed.All {
        /// The rows in their sections; one section named `nil` for an unsectioned statement.
        public var sections: SQLite.Sections<Element, String?> { projectedValue.value }
    }

    extension SQLite.Observed.Store {
        /// Starts without waiting for the first value, as the property wrappers do.
        func start<Element: Sendable, QueryValue: SQL.QueryRepresentable>(
            _ statement: some SQL::SQL.Statement<QueryValue>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Value == SQLite.Sections<Element, String?>, Element == QueryValue.QueryOutput {
            start(Unsectioned<QueryValue>(query: statement.query), database: database, scheduling: scheduler)
        }

        func start<Element: Sendable>(
            _ statement: SQL.Select<(), Element, ()>,
            sectionBy sectioning: SQLite.Sectioning<String?>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Value == SQLite.Sections<Element, String?>, Element: SQL::SQL.Table, Element.QueryOutput == Element {
            let sectioned: SQL.Select<(Element, String?), Element, ()> = sectionedColumns(of: Element.self, sectioning) + statement
            start(Sectioned<Element>(query: sectioned.query), database: database, scheduling: scheduler)
        }

        func start<Element: Sendable, QueryValue: SQL.QueryRepresentable, From: SQL::SQL.Table>(
            _ statement: SQL.Select<QueryValue, From, ()>,
            sectionBy sectioning: SQLite.Sectioning<String?>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) where Value == SQLite.Sections<Element, String?>, Element == QueryValue.QueryOutput {
            let ordered: SQL.Select<QueryValue, From, ()> = sectionedOrder(of: From.self, sectioning) + statement
            let sectioned: SQL.Select<(QueryValue, String?), From, ()> = ordered + sectionedColumn(of: From.self, sectioning)
            start(Sectioned<QueryValue>(query: sectioned.query), database: database, scheduling: scheduler)
        }
    }

    extension SQLite.Observed.Store {
        /// As sqlite-data's `load`: returns once the first value is in, and follows the statement until cancelled.
        @discardableResult
        public func load<Element: Sendable, QueryValue: SQL.QueryRepresentable>(
            _ statement: some SQL::SQL.Statement<QueryValue>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) async throws(ISO.`9075`.Error) -> SQLite.Observed.Subscription where Value == SQLite.Sections<Element, String?>, Element == QueryValue.QueryOutput {
            return try await load(Unsectioned<QueryValue>(query: statement.query), database: database, scheduling: scheduler)
        }

        @discardableResult
        public func load<Element: Sendable>(
            _ statement: SQL.Select<(), Element, ()>,
            sectionBy sectioning: SQLite.Sectioning<String?>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) async throws(ISO.`9075`.Error) -> SQLite.Observed.Subscription where Value == SQLite.Sections<Element, String?>, Element: SQL::SQL.Table, Element.QueryOutput == Element {
            let sectioned: SQL.Select<(Element, String?), Element, ()> = sectionedColumns(of: Element.self, sectioning) + statement
            return try await load(Sectioned<Element>(query: sectioned.query), database: database, scheduling: scheduler)
        }

        @discardableResult
        public func load<Element: Sendable, QueryValue: SQL.QueryRepresentable, From: SQL::SQL.Table>(
            _ statement: SQL.Select<QueryValue, From, ()>,
            sectionBy sectioning: SQLite.Sectioning<String?>,
            database: SQLite.Database,
            scheduling scheduler: SQLite.Scheduler = .immediate
        ) async throws(ISO.`9075`.Error) -> SQLite.Observed.Subscription where Value == SQLite.Sections<Element, String?>, Element == QueryValue.QueryOutput {
            let ordered: SQL.Select<QueryValue, From, ()> = sectionedOrder(of: From.self, sectioning) + statement
            let sectioned: SQL.Select<(QueryValue, String?), From, ()> = ordered + sectionedColumn(of: From.self, sectioning)
            return try await load(Sectioned<QueryValue>(query: sectioned.query), database: database, scheduling: scheduler)
        }
    }
#endif
