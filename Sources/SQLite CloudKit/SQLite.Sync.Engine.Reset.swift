#if CloudKit
    #if canImport(CloudKit)
        public import SQLite_SQL

        extension SQLite.Sync.Engine {
            /// The delegate an engine has when it is given none: on a sign-out or an account switch it removes the
            /// local data, as ``Delegate``'s default implementation does.
            public final class Reset: Delegate {
                public init() {}
            }
        }
    #endif
#endif
