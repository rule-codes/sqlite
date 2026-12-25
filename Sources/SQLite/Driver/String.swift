#if SQL
    internal import SQLite_SQL

    extension String {
        var folded: String {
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

    extension String {
        var saysAutoincrement: Bool {
            var rest = self[...]
            var word = ""
            while let character = rest.first {
                if character.isLetter || character.isNumber || character == "_" {
                    word.append(character)
                    rest.removeFirst()
                    continue
                }
                if word.folded == "autoincrement" { return true }
                word = ""
                if character == "'" || character == "\"" || character == "`" || character == "[" {
                    let end: Character = character == "[" ? "]" : character
                    rest = rest.dropFirst().drop { $0 != end }.dropFirst()
                } else if rest.hasPrefix("--") {
                    rest = rest.drop { !$0.isNewline }
                } else if rest.hasPrefix("/*") {
                    rest = rest.dropFirst(2)
                    while !rest.isEmpty, !rest.hasPrefix("*/") { rest = rest.dropFirst() }
                    rest = rest.dropFirst(2)
                } else {
                    rest.removeFirst()
                }
            }
            return word.folded == "autoincrement"
        }
    }
#endif
