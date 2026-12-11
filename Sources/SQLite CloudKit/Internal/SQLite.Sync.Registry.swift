#if CloudKit
    #if canImport(CloudKit)
        package import SQL
        package import SQLite_SQL

        extension SQLite.Sync {
            package struct Registry: Sendable {
                package private(set) var all: [any SQLite.Sync.Table]
                package private(set) var privates: Set<String>
                private var byName: [String: any SQLite.Sync.Table]
            }
        }

        extension SQLite.Sync.Registry {
            package init() {
                self.init(all: [], privates: [], byName: [:])
            }

            package init<
                each T1: SQL.Keyed.Table & _SendableMetatype,
                each T2: SQL.Keyed.Table & _SendableMetatype
            >(
                tables: repeat (each T1).Type,
                privateTables: repeat (each T2).Type
            )
            where
                repeat (each T1).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T1).TableColumns.PrimaryColumn: SQL.Columns.Writable,
                repeat (each T2).PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                repeat (each T2).TableColumns.PrimaryColumn: SQL.Columns.Writable
            {
                self.init(all: [], privates: [], byName: [:])
                for table in repeat each tables {
                    insert(SQLite.Sync.Entry(for: table))
                }
                for table in repeat each privateTables {
                    insert(SQLite.Sync.Entry(for: table))
                    privates.insert(table.tableName)
                }
            }

            package func adding<T: SQL.Keyed.Table & _SendableMetatype>(_ table: T.Type) -> Self
            where
                T.PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                T.TableColumns.PrimaryColumn: SQL.Columns.Writable
            {
                var registry = self
                registry.insert(SQLite.Sync.Entry(for: table))
                return registry
            }

            package func removing(_ table: (some SQL.Keyed.Table).Type) -> Self {
                var registry = self
                registry.all.removeAll { ObjectIdentifier($0.base) == ObjectIdentifier(table) }
                registry.byName = registry.byName.filter { ObjectIdentifier($0.value.base) != ObjectIdentifier(table) }
                return registry
            }

            package subscript(name: String) -> (any SQLite.Sync.Table)? {
                byName[name]
            }

            private mutating func insert(_ table: some SQLite.Sync.Table) {
                guard byName[table.base.tableName] == nil else { return }
                byName[table.base.tableName] = table
                all.append(table)
            }
        }
    #endif
#endif
