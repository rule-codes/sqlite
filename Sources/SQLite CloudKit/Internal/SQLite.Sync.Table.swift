#if CloudKit
    #if canImport(CloudKit)
        package import SQL
        package import SQLite_SQL

        extension SQLite.Sync {
            /// A table the engine synchronizes, with the type of its rows.
            package protocol Table<Base>: Hashable, Sendable {
                associatedtype Base: SQL.Keyed.Table & _SendableMetatype
                where
                    Base.PrimaryKey.QueryOutput: SQLite.Sync.Identifier,
                    Base.TableColumns.PrimaryColumn: SQL.Columns.Writable
                var base: Base.Type { get }
            }
        }
    #endif
#endif
