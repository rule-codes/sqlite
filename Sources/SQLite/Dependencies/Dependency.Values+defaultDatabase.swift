#if Dependencies
    public import Dependency

    extension SQLite.Database {
        fileprivate enum Key: Dependency.Key {}
    }

    extension SQLite.Database.Key {
        static var liveValue: SQLite.Database { .unconfigured }
        static var testValue: SQLite.Database { .unconfigured }
    }

    extension SQLite.Database {
        fileprivate static var unconfigured: SQLite.Database {
            do throws(SQLite.Error) {
                return try SQLite.Database()
            } catch {
                preconditionFailure("an empty database in memory could not be opened: \(error)")
            }
        }
    }

    extension Dependency.Values {
        // swift-linter:disable:next compound identifier
        // REASON: defaultDatabase is the name every SQLite consumer and the examples already read through @Dependency.
        public var defaultDatabase: SQLite.Database {
            get { self[SQLite.Database.Key.self] }
            set { self[SQLite.Database.Key.self] = newValue }
        }
    }
#endif
