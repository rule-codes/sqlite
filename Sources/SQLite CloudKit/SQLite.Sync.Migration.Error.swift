#if CloudKit
    #if canImport(CloudKit)
        public import SQLite
        public import SQLite_SQL

        extension SQLite.Sync.Migration {
            public enum Error: Swift.Error, Sendable {
                /// The table does not exist in the database.
                case tableNotFound(String)
                /// The table has a primary key that is not a single integer.
                case invalidPrimaryKey
                /// A foreign key references a table outside the migration.
                case invalidForeignKey
                /// After the migration, these references point at no row.
                case foreignKeyViolations([SQLite.Pragma.Foreign.Key.Check])
                /// A table's schema could not be read.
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
