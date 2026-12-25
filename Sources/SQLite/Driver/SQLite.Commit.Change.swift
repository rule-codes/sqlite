#if SQL
    public import SQLite_SQL

    extension SQLite.Commit {
        @frozen public enum Change: Sendable, Hashable {
            case rows([Int64: Row])

            case whole
        }
    }
#endif
