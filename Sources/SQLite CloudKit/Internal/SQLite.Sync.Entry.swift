#if CloudKit
    #if canImport(CloudKit)
        package import SQL
        package import SQLite_SQL

        extension SQLite.Sync {
            /// The table of `Base` in the engine's list of tables.
            package struct Entry<
                Base: SQL.Keyed.Table & _SendableMetatype
            >: SQLite.Sync.Table
            where
                Base.PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                Base.TableColumns.PrimaryColumn: SQL.Columns.Writable
            {
                package init(for table: Base.Type = Base.self) {}
            }
        }

        extension SQLite.Sync.Entry {
            package var base: Base.Type { Base.self }
        }
    #endif
#endif
