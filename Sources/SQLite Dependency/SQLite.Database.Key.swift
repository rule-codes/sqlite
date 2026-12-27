#if SQL && Dependencies
    public import Dependency
    internal import ISO_9075_3
    public import SQLite
    public import SQLite_SQL

    extension SQLite.Database {
        fileprivate enum Key: Dependency.Key {}
    }

    extension SQLite.Database.Key {
        static var liveValue: SQLite.Database.Opening { .unconfigured }
        static var testValue: SQLite.Database.Opening { .unconfigured }
    }

    extension Dependency.Values {
        public var defaultDatabase: SQLite.Database.Opening {
            get { self[SQLite.Database.Key.self] }
            set { self[SQLite.Database.Key.self] = newValue }
        }
    }

    extension SQLite.Database {
        static let unconfiguredMessage =
            "No default database is set. Set Dependency.Values.defaultDatabase, for example with prepareDependencies at launch or withDependencies in a test, or pass database: explicitly."
    }

    extension SQLite.Database.Opening {
        fileprivate static var unconfigured: Self { Self(failure: .connection(SQLite.Database.unconfiguredMessage)) }

        static var configured: Self { Dependency.Context.current.defaultDatabase }
    }
#endif
