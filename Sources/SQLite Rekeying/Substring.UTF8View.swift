#if SQL
    internal import ISO_9075_2
    import SQLite_SQL

    extension Substring.UTF8View {
        mutating func rewriteSchema(
            dropUniqueConstraints: Bool,
            oldPrimaryKey: String?,
            newPrimaryKey: String,
            foreignKeys: [String],
            uuidFunction: String
        ) throws(SQLite.Rekeying.Error) -> String {
            let schema = self
            var index = startIndex
            var newSchema = ""

            func flush() {
                newSchema.append(String(Substring(schema[index..<startIndex])))
                index = startIndex
            }

            guard parseKeywords(["CREATE", "TABLE"]) else { throw .syntax }
            parseKeywords(["IF", "NOT", "EXISTS"])
            guard try parseIdentifier() != nil else { throw .syntax }
            index = startIndex
            parseTrivia()
            guard parseOpen() else { throw .syntax }
            let trivia = parseTrivia()
            flush()
            if oldPrimaryKey == nil {
                newSchema.append(
                    """
                    \(ISO.`9075`.`2`.Identifier(newPrimaryKey).delimited) TEXT PRIMARY KEY NOT NULL \
                    ON CONFLICT REPLACE DEFAULT (\(ISO.`9075`.`2`.Identifier(uuidFunction).delimited)()),\(trivia)
                    """
                )
            }
            func parseToNextColumnDefinitionOrTableConstraint(
                skipIf shouldSkip: Bool
            ) throws(SQLite.Rekeying.Error) {
                guard
                    parsed({ (substring: inout Self) throws(SQLite.Rekeying.Error) in
                        try substring.parseBalanced(upTo: UInt8(ascii: ","))
                    }) != nil
                else {
                    try parseBalanced(upTo: UInt8(ascii: ")"))
                    if shouldSkip {
                        index = startIndex
                    }
                    return
                }
                if shouldSkip {
                    index = startIndex
                }
                flush()
                _ = popFirst()
            }
            while peek({ !$0.parseTableConstraint() }), let columnName = try parseIdentifier() {
                parseTrivia()
                if columnName == oldPrimaryKey {
                    newSchema.append(
                        """
                        \(ISO.`9075`.`2`.Identifier(columnName).delimited) TEXT PRIMARY KEY NOT NULL \
                        ON CONFLICT REPLACE DEFAULT (\(ISO.`9075`.`2`.Identifier(uuidFunction).delimited)())
                        """
                    )
                } else if foreignKeys.contains(columnName) {
                    flush()
                    if peek({ !$0.parseColumnConstraint() }),
                        parsed({ (substring: inout Self) throws(SQLite.Rekeying.Error) in
                            try substring.parseIdentifier()
                        }) != nil
                    {
                        index = startIndex
                        newSchema.append("TEXT")
                    }
                }

                if dropUniqueConstraints, columnName != oldPrimaryKey {
                    if let range = peek({ $0.parseUniqueConstraintRange() }) {
                        newSchema.append(String(Substring(schema[index..<range.lowerBound])))
                        index = range.upperBound
                    }
                }

                try parseToNextColumnDefinitionOrTableConstraint(skipIf: columnName == oldPrimaryKey)
            }

            while peek({ $0.parseTableConstraint() }) {
                try parseToNextColumnDefinitionOrTableConstraint(
                    skipIf: parseKeywords(["PRIMARY", "KEY"])
                        || dropUniqueConstraints && parseKeyword("UNIQUE")
                )
            }
            self = dropFirst(count)
            flush()
            return newSchema
        }

        func peek<R, Thrown>(_ body: (inout Self) throws(Thrown) -> R) throws(Thrown) -> R {
            var substring = self
            return try body(&substring)
        }

        mutating func parsed<R>(_ body: (inout Self) throws(SQLite.Rekeying.Error) -> R) -> R? {
            let substring = self
            do throws(SQLite.Rekeying.Error) {
                return try body(&self)
            } catch {
                self = substring
                return nil
            }
        }

        mutating func parseUniqueConstraintRange() -> Range<String.Index>? {
            var probe = self
            guard
                let constraintEndIndex = probe.parsed({
                    (substring: inout Self) throws(SQLite.Rekeying.Error) in
                    try substring.parseBalanced { [UInt8(ascii: ","), UInt8(ascii: ")")].contains($0.first) }
                    return substring.startIndex
                })
            else { return nil }

            var constraint = self[..<constraintEndIndex]
            guard
                constraint.parsed({ (substring: inout Self) throws(SQLite.Rekeying.Error) in
                    try substring.parseBalanced(upTo: { $0.peek { $0.parseKeyword("UNIQUE") } })
                }) != nil
            else { return nil }
            let startIndex = constraint.startIndex
            constraint.parseKeyword("UNIQUE")
            if constraint.parseKeywords(["ON", "CONFLICT"]) {
                guard
                    ["ABORT", "FAIL", "IGNORE", "REPLACE", "ROLLBACK"].contains(
                        where: { constraint.parseKeyword($0) }
                    )
                else { return nil }
            }
            return startIndex..<constraint.startIndex
        }

        mutating func parseBalanced(upTo endCharacter: UTF8.CodeUnit = UInt8(ascii: ",")) throws(SQLite.Rekeying.Error) {
            try parseBalanced { $0.first == endCharacter }
        }

        mutating func parseBalanced(upTo predicate: (inout Self) throws(SQLite.Rekeying.Error) -> Bool) throws(SQLite.Rekeying.Error) {
            let substring = self
            var parenDepth = 0
            while !isEmpty {
                if parseComment() { continue }
                if parenDepth == 0, try predicate(&self) {
                    return
                }

                switch first {
                case UInt8(ascii: "("):
                    parenDepth += 1
                    _ = popFirst()

                case UInt8(ascii: ")"):
                    parenDepth -= 1
                    _ = popFirst()

                case UInt8(ascii: "\""), UInt8(ascii: "`"), UInt8(ascii: "["):
                    _ = try parseIdentifier()

                case UInt8(ascii: "'"):
                    _ = popFirst()
                    _ = try parseQuoted(UInt8(ascii: "'"))

                default:
                    _ = popFirst()
                    continue
                }
            }
            self = substring
            throw .syntax
        }

        mutating func parseTableConstraint() -> Bool {
            parseKeyword("CONSTRAINT")
                || parseKeywords(["PRIMARY", "KEY"])
                || parseKeyword("UNIQUE")
                || parseKeyword("CHECK")
                || parseKeywords(["FOREIGN", "KEY"])
        }

        mutating func parseColumnConstraint() -> Bool {
            parseKeyword("CONSTRAINT")
                || parseKeywords(["PRIMARY", "KEY"])
                || parseKeywords(["NOT", "NULL"])
                || parseKeyword("UNIQUE")
                || parseKeyword("CHECK")
                || parseKeyword("DEFAULT")
                || parseKeyword("COLLATE")
                || parseKeywords(["REFERENCES"])
                || parseKeywords(["GENERATED", "ALWAYS"])
                || parseKeyword("AS")
        }

        mutating func parseOpen() -> Bool {
            guard first == UInt8(ascii: "(") else { return false }
            _ = popFirst()
            return true
        }

        mutating func parseIdentifier() throws(SQLite.Rekeying.Error) -> String? {
            parseTrivia()
            guard let opening = first else { return nil }
            switch opening {
            case UInt8(ascii: "\""), UInt8(ascii: "`"), UInt8(ascii: "["):
                _ = popFirst()
                return try parseQuoted(opening)

            default:
                let identifier = prefix { !Self.isSpace($0) && ![UInt8(ascii: "("), UInt8(ascii: ")"), UInt8(ascii: ",")].contains($0) }
                self = dropFirst(identifier.count)
                return identifier.isEmpty ? nil : String(Substring(identifier))
            }
        }

        mutating func parseQuoted(_ startDelimiter: UTF8.CodeUnit) throws(SQLite.Rekeying.Error) -> String? {
            let endDelimiter: UTF8.CodeUnit = startDelimiter == UInt8(ascii: "[") ? UInt8(ascii: "]") : startDelimiter
            var identifier: [UTF8.CodeUnit] = []
            while let byte = popFirst() {
                if byte == endDelimiter {
                    guard startDelimiter == endDelimiter, first == startDelimiter else {
                        return String(decoding: identifier, as: UTF8.self)
                    }
                    identifier.append(byte)
                    _ = popFirst()
                } else {
                    identifier.append(byte)
                }
            }
            throw .syntax
        }

        @discardableResult
        mutating func parseKeywords(_ keywords: [String]) -> Bool {
            let substring = self
            guard keywords.allSatisfy({ parseKeyword($0) })
            else {
                self = substring
                return false
            }
            return true
        }

        @discardableResult
        mutating func parseKeyword(_ keyword: String) -> Bool {
            parseTrivia()
            let count = keyword.utf8.count
            guard prefix(count).elementsEqual(keyword.utf8, by: { $0 & 0b1101_1111 == $1 })
            else {
                return false
            }
            self = dropFirst(count)
            return true
        }

        mutating func parseComment() -> Bool {
            if starts(with: "--".utf8) {
                while let next = first, next != UInt8(ascii: "\n"), !starts(with: "\r\n".utf8) { _ = popFirst() }
                return true
            }
            guard starts(with: "/*".utf8) else { return false }
            self = dropFirst(2)
            while !isEmpty, !starts(with: "*/".utf8) { self = dropFirst() }
            self = dropFirst(2)
            return true
        }

        @discardableResult
        mutating func parseTrivia() -> String {
            var trivia = ""
            while let next = first {
                if parseComment() { continue }
                guard Self.isSpace(next) else { break }
                trivia += Substring(prefix(while: Self.isSpace))
                self = drop(while: Self.isSpace)
            }
            return trivia
        }

        static func isSpace(_ byte: UTF8.CodeUnit) -> Bool {
            [0x20, 0x09, 0x0A, 0x0C, 0x0D].contains(byte)
        }
    }
#endif
