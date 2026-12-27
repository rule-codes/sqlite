#if SQL
    internal import SQLite

    extension String {
        var saysAutoincrement: Bool {
            var rest = self[...].utf8
            while let byte = rest.first {
                switch byte {
                case UInt8(ascii: "'"), UInt8(ascii: "\""), UInt8(ascii: "`"), UInt8(ascii: "["):
                    let end = byte == UInt8(ascii: "[") ? UInt8(ascii: "]") : byte
                    rest = rest.dropFirst().drop { $0 != end }.dropFirst()

                case UInt8(ascii: "-") where rest.starts(with: "--".utf8):
                    rest = rest.drop { $0 != UInt8(ascii: "\n") }

                case UInt8(ascii: "/") where rest.starts(with: "/*".utf8):
                    rest = rest.dropFirst(2)
                    while !rest.isEmpty, !rest.starts(with: "*/".utf8) { rest = rest.dropFirst() }
                    rest = rest.dropFirst(2)

                default:
                    let word = rest.prefix(while: Self.isWord)
                    if String(Substring(word)).folded == "autoincrement" { return true }
                    rest = rest.dropFirst(Swift.max(word.count, 1))
                }
            }
            return false
        }

        private static func isWord(_ byte: UTF8.CodeUnit) -> Bool {
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "0")...UInt8(ascii: "9"),
                UInt8(ascii: "_"), UInt8(ascii: "$"), 0x80...:
                true

            default: false
            }
        }
    }
#endif
