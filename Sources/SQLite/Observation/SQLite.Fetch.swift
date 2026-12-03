public import SQLite_SQL

#if Observation

    extension SQLite {
        @MainActor
        @propertyWrapper
        public struct Fetch<Value: Sendable> {
            public let projectedValue: SQLite.FetchStore<Value>

            public var wrappedValue: Value { projectedValue.value }

            public init(wrappedValue: Value) {
                projectedValue = SQLite.FetchStore(value: wrappedValue)
            }

            public init(
                wrappedValue: Value,
                _ request: some SQLite.FetchKeyRequest<Value>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) {
                projectedValue = SQLite.FetchStore(value: wrappedValue, request, database: database, scheduling: scheduler)
            }
        }
    }
#endif
