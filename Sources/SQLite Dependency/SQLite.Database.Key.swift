#if SQL && Dependencies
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
        public var defaultDatabase: SQLite.Database? {
            get { self[SQLite.Database.Key.self] }
            set { self[SQLite.Database.Key.self] = newValue }
        }
    }

    extension SQLite.Database {
        static let unconfiguredMessage =
            "No default database is set. Set Dependency.Values.defaultDatabase, for example with prepareDependencies at launch or withDependencies in a test, or pass database: explicitly."

        static var configured: SQLite.Database? {
            Dependency.Context.current.defaultDatabase
        }
    }
#endif
