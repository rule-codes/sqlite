#if Observation
    public import SQLite_SQL
    extension SQLite {
        /// Values that follow the database: each holds a fetch's value and takes the value each later write leaves.
        public enum Observed {}
    }

    extension SQLite {
        @available(*, deprecated, renamed: "SQLite.Observed.All")
        public typealias FetchAll = SQLite.Observed.All

        @available(*, deprecated, renamed: "SQLite.Observed.One")
        public typealias FetchOne = SQLite.Observed.One

        @available(*, deprecated, renamed: "SQLite.Observed.Store")
        public typealias FetchStore = SQLite.Observed.Store

        @available(*, deprecated, renamed: "SQLite.Observed.Subscription")
        public typealias FetchSubscription = SQLite.Observed.Subscription
    }
#endif
