#if CloudKit
    public import SQLite_SQL

    extension SQLite {
        @frozen public enum Sync {}
    }
#endif
