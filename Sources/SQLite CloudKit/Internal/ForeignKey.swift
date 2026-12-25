#if SQL && CloudKit
    #if canImport(CloudKit)
        package import SQL
        import SQL_Macros
        public import SQLite_SQL

        @Table
        package struct ForeignKey {
            let table: String
            let from: String
            let to: String
            let onUpdate: SQLite.Pragma.Foreign.Key.Action
            let onDelete: SQLite.Pragma.Foreign.Key.Action
            let isNotNull: Bool
        }
    #endif

#endif
