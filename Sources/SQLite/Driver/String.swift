#if SQL
    internal import SQLite_SQL

    extension String {
        package var folded: String {
            utf8.contains { (0x41...0x5A).contains($0) }
                ? String(decoding: utf8.lazy.map { (0x41...0x5A).contains($0) ? $0 | 0x20 : $0 }, as: UTF8.self)
                : self
        }

        var namesReplacePolicy: Bool {
            var rest = folded[...]
            while let word = rest.firstRange(of: "replace") {
                rest = rest[word.upperBound...]
                let next = rest.utf8.drop { $0 == 0x20 || $0 == 0x09 || $0 == 0x0A || $0 == 0x0D }
                if next.first != UInt8(ascii: "(") { return true }
            }
            return false
        }
    }
#endif
