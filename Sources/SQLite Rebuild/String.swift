#if SQL
    internal import SQLite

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
