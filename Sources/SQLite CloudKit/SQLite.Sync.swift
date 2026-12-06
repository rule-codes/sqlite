#if CloudKit
    public import SQLite_SQL

    extension SQLite {
        /// Synchronization of a database's tables with CloudKit: the engine, its delegate and the metadata it keeps.
        public enum Sync {}
    }
#endif
