#if SQL
    public import SQLite_SQL

    extension SQLite.Tokenizer {
        @frozen public struct Token: Hashable, Sendable {
            public var text: String

            public var range: Range<Int>

            public var colocated: Bool

            public init(_ text: String, at range: Range<Int>, colocated: Bool = false) {
                self.text = text
                self.range = range
                self.colocated = colocated
            }
        }
    }
#endif
