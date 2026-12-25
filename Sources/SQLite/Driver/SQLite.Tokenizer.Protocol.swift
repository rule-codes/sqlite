#if SQL
    public import SQLite_SQL

    extension SQLite.Tokenizer {
        public protocol `Protocol` {
            static var name: String { get }

            var base: SQLite.Tokenizer.Base? { get }

            init(arguments: [String]) throws(SQLite.Error)

            func tokens(
                in text: String,
                for reason: SQLite.Tokenizer.Reason,
                base: [SQLite.Tokenizer.Token]
            ) throws(SQLite.Error) -> [SQLite.Tokenizer.Token]
        }
    }

    extension SQLite.Tokenizer.`Protocol` {
        public var base: SQLite.Tokenizer.Base? { nil }
    }
#endif
