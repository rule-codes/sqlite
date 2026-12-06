#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync {
            /// What a migration of tables to synchronizable primary keys keeps, and how it fails.
            public enum Migration {}
        }
    #endif

#endif
