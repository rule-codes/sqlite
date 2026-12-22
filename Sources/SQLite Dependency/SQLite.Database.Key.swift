#if Dependencies
    public import Dependency
    public import SQLite
    public import SQLite_SQL

    extension SQLite.Database {
        fileprivate enum Key: Dependency.Key {}
    }

    extension SQLite.Database.Key {
        static var liveValue: SQLite.Database? { nil }
        static var testValue: SQLite.Database? { nil }
    }

    extension Dependency.Values {
        // swift-linter:disable:next compound identifier
        // REASON: defaultDatabase is the name every SQLite consumer and the examples already read through @Dependency.
        public var defaultDatabase: SQLite.Database {
            get {
                guard let database = self[SQLite.Database.Key.self] else {
                    preconditionFailure(SQLite.Database.unconfiguredMessage)
                }
                return database
            }
            set { self[SQLite.Database.Key.self] = newValue }
        }

        var configuredDatabase: SQLite.Database? {
            self[SQLite.Database.Key.self]
        }
    }

    extension SQLite.Database {
        static let unconfiguredMessage =
            "No default database is set. Set Dependency.Values.defaultDatabase, for example with prepareDependencies at launch or withDependencies in a test, or pass database: explicitly."

        static var configured: SQLite.Database? {
            Dependency.Context.current.configuredDatabase
        }
    }
#endif
