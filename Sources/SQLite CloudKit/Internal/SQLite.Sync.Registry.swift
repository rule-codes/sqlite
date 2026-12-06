#if CloudKit
    #if canImport(CloudKit)
        package import SQL
        package import SQLite_SQL

        extension SQLite.Sync {
            /// The tables an engine synchronizes, in the order they were given, each table once, with the names of the
            /// tables that stay in the private database.
            package struct Registry: Sendable {
                package private(set) var all: [any SQLite.Sync.Table]
                package private(set) var privates: Set<String>
                private var byName: [String: any SQLite.Sync.Table]
            }
        }

        extension SQLite.Sync.Registry {
            /// No tables.
            package init() {
                self.init(all: [], privates: [], byName: [:])
            }

            /// The tables of `tables` and of `privateTables`, the second kept in the private database.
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

            /// These tables and `table` after them.
            package func adding<T: SQL.Keyed.Table & _SendableMetatype>(_ table: T.Type) -> Self
            where
                T.PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                T.TableColumns.PrimaryColumn: SQL.Columns.Writable
            {
                var registry = self
                registry.insert(SQLite.Sync.Entry(for: table))
                return registry
            }

            /// These tables without `table`.
            package func removing(_ table: (some SQL.Keyed.Table).Type) -> Self {
                var registry = self
                registry.all.removeAll { ObjectIdentifier($0.base) == ObjectIdentifier(table) }
                registry.byName = registry.byName.filter { ObjectIdentifier($0.value.base) != ObjectIdentifier(table) }
                return registry
            }

            /// The table named `name`, if the engine synchronizes it.
            package subscript(name: String) -> (any SQLite.Sync.Table)? {
                byName[name]
            }

            /// Appends `table`, unless a table of its name is already here.
            private mutating func insert(_ table: some SQLite.Sync.Table) {
                guard byName[table.base.tableName] == nil else { return }
                byName[table.base.tableName] = table
                all.append(table)
            }
        }
    #endif
#endif
