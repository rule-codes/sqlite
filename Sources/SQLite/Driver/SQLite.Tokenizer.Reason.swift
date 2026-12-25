#if SQL
    public import SQLite_SQL

    extension SQLite.Tokenizer {
        @frozen public enum Reason: Hashable, Sendable {
            case document

            case query

            case prefix

            case auxiliary
        }
    }

    extension SQLite.Tokenizer.Reason {
        init(flags: Int32) {
            self =
                if flags & 0x0008 != 0 {
                    .auxiliary
                } else if flags & 0x0004 != 0 {
                    .document
                } else if flags & 0x0002 != 0 {
                    .prefix
                } else {
                    .query
                }
        }
    }
#endif
