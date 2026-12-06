#if Observation
    public import SQLite_SQL
    extension SQLite {
        /// Values that follow the database: each holds a fetch's value and takes the value each later write leaves.
        public enum Observed {}
    }

#endif
