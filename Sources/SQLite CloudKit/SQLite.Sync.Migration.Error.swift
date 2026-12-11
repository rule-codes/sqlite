#if CloudKit
    #if canImport(CloudKit)
        import SQLite
        public import SQLite_SQL

        extension SQLite.Sync.Migration {
            // UNFROZEN: more migration failures can be added.
            public enum Error: Swift.Error, Sendable {
                case tableNotFound(String)
                case invalidPrimaryKey
                case invalidForeignKey
                case foreignKeyViolations([SQLite.Pragma.Foreign.Key.Check])
                case syntax
            }
        }

        extension SQLite.Sync.Migration.Error: CustomStringConvertible {
            public var description: String {
                switch self {
                case .tableNotFound(let tableName):
                    "Table not found. The table '\(tableName)' does not exist in the database."

                case .invalidPrimaryKey:
                    """
                    Invalid primary key. The table must have either no primary key or a single integer \
                    primary key to migrate.
                    """

                case .invalidForeignKey:
                    "Invalid foreign key. All foreign keys must reference tables included in this migration."

                case .foreignKeyViolations(let checks):
                    checks.reduce(into: "") { text, check in
                        if !text.isEmpty { text += "\n" }
                        text += "\(check.table)'s reference to \(check.parent) has a violation."
                    }

                case .syntax:
                    "The table's schema could not be read."
                }
            }
        }
    #endif

#endif
