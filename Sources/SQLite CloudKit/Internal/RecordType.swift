#if SQL && CloudKit
    #if canImport(CloudKit)
        package import SQLite_SQL
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_recordTypes")
        package struct RecordType: Hashable {
            @Column("tableName", primaryKey: true)
            package let name: String
            package let schema: String
            @Column("tableInfo", as: SQLite.JSON.Representation<Set<TableInfo>>.self)
            package let columns: Set<TableInfo>

            package static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.name == rhs.name && lhs.schema == rhs.schema && lhs.columns == rhs.columns
            }

            package func hash(into hasher: inout Hasher) {
                hasher.combine(name)
                hasher.combine(schema)
                hasher.combine(columns)
            }
        }
    #endif

#endif
