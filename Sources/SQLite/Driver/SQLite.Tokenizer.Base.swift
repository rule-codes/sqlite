#if SQL
    public import SQLite_SQL

    extension SQLite.Tokenizer {
        @frozen public struct Base: Hashable, Sendable {
            public var name: String

            public var arguments: [String]

            public init(_ name: String, arguments: [String] = []) {
                self.name = name
                self.arguments = arguments
            }
        }
    }

    extension SQLite.Tokenizer.Base {
        public static var unicode61: Self { Self("unicode61") }

        public static var ascii: Self { Self("ascii") }

        public static var trigram: Self { Self("trigram") }

        public static var porter: Self { Self("porter", arguments: ["unicode61"]) }
    }
#endif
