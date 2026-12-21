#if CloudKit
    #if canImport(CloudKit)
        package import SQLite_SQL
        package import SQL
        import SQL_Macros

        @Table("rulecodes_icloud_recordTypes")
        package struct RecordType: Hashable {
            @Column(primaryKey: true)
            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            package let tableName: String
            package let schema: String
            @Column(as: SQLite.JSON.Representation<Set<TableInfo>>.self)
            // swift-linter:disable:next compound identifier
            // REASON: the name is a column of the stored sync metadata, which existing databases hold.
            package let tableInfo: Set<TableInfo>

            package static func == (lhs: Self, rhs: Self) -> Bool {
                lhs.tableName == rhs.tableName && lhs.schema == rhs.schema && lhs.tableInfo == rhs.tableInfo
            }

            package func hash(into hasher: inout Hasher) {
                hasher.combine(tableName)
                hasher.combine(schema)
                hasher.combine(tableInfo)
            }
        }
    #endif

#endif
