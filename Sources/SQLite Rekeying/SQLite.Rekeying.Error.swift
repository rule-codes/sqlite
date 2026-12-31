#if SQL
    import ISO_9075_2
    import ISO_9075_3
    import SQLite
    public import SQLite_Handle_Error
    public import SQLite_Rebuild
    public import SQLite_SQL

    extension SQLite.Rekeying {
        // UNFROZEN: more rekeying failures can be added.
        public enum Error: Swift.Error {
            case database(SQLite.Error)
            case tableNotFound(String)
            case invalidPrimaryKey
            case invalidForeignKey
            case foreignKeyViolations([SQLite.Pragma.Foreign.Key.Check])
            case syntax
            case rebuild(SQLite.Rebuild.Error)
        }
    }

    extension SQLite.Rekeying.Error: CustomStringConvertible {
        public var description: String {
            switch self {
            case .database(let error): error.description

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

            case .rebuild(let error): error.description
            }
        }
    }

    extension SQLite.Rekeying.Error {
        static func lift<T>(_ body: () throws(ISO.`9075`.`3`.Error) -> T) throws(Self) -> T {
            do throws(ISO.`9075`.`3`.Error) {
                return try body()
            } catch {
                throw .database(SQLite.Error(error))
            }
        }
    }

    extension SQLite.Rekeying.Error: Swift.Equatable {}
    extension SQLite.Rekeying.Error: Swift.Hashable {}
#endif
