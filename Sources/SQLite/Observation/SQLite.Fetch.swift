#if Observation
    public import SQLite_SQL

    extension SQLite {
        @MainActor
        @propertyWrapper
        @frozen public struct Fetch<Value: Sendable> {
            // swift-linter:disable:next compound identifier
            // REASON: Swift names the storage of a property wrapper `wrappedValue` and its projection `projectedValue`.
            public let projectedValue: SQLite.Observed.Store<Value>

            // swift-linter:disable:next compound identifier
            // REASON: Swift names the storage of a property wrapper `wrappedValue` and its projection `projectedValue`.
            public var wrappedValue: Value { projectedValue.value }

            public init(wrappedValue: Value) {
                projectedValue = SQLite.Observed.Store(value: wrappedValue)
            }

            public init(
                wrappedValue: Value,
                _ request: some SQLite.Request<Value>,
                database: SQLite.Database,
                scheduling scheduler: SQLite.Scheduler = .immediate
            ) {
                projectedValue = SQLite.Observed.Store(value: wrappedValue, request, database: database, scheduling: scheduler)
            }
        }
    }
#endif
