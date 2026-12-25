#if SQL && CloudKit
    #if canImport(CloudKit)
        package import SQL
        import SQL_Macros
        package import SQLite
        package import SQLite_SQL

        extension SQLite.Sync {
            @Table("rulecodes_icloud_setups")
            package struct Setup: Equatable, Sendable {
                @Column(primaryKey: true)
                package let name: String
                package let added: Bool
                @Column(as: SQLite.JSON.Representation<Set<String>>.self)
                package let changed: Set<String>
                package let position: Int
            }
        }
    #endif

#endif
