#if SQL
    import SQLite_SQL

    extension Substring {
        mutating func rewriteSchema(
            dropUniqueConstraints: Bool,
            oldPrimaryKey: String?,
            newPrimaryKey: String,
            foreignKeys: [String],
            uuidFunction: String
        ) throws(SQLite.Rekeying.Error) -> String {
            var index = startIndex
            var newSchema = ""

            func flush() {
                newSchema.append(String(base[index..<startIndex]))
                index = startIndex
            }

            guard parseKeywords(["CREATE", "TABLE"]) else { throw .syntax }
            parseKeywords(["IF", "NOT", "EXISTS"])
            parseTrivia()
            guard try parseIdentifier() != nil else { throw .syntax }
            index = startIndex
            parseTrivia()
            guard parseOpen() else { throw .syntax }
            let trivia = parseTrivia()
            flush()
            if oldPrimaryKey == nil {
                newSchema.append(
                    """
                    \(newPrimaryKey.quoted()) TEXT PRIMARY KEY NOT NULL \
                    ON CONFLICT REPLACE DEFAULT (\(uuidFunction.quoted())()),\(trivia)
                    """
                )
            }
            func parseToNextColumnDefinitionOrTableConstraint(
                skipIf shouldSkip: Bool
            ) throws(SQLite.Rekeying.Error) -> Bool {
                guard
                    parsed({ (substring: inout Substring) throws(SQLite.Rekeying.Error) in
                        try substring.parseBalanced(upTo: ",")
                    }) != nil
                else {
                    try parseBalanced(upTo: ")")
                    if shouldSkip {
                        index = startIndex
                    }
                    return true
                }
                if shouldSkip {
                    index = startIndex
                }
                flush()
                _ = popFirst()
                return false
            }
            while try peek({ (substring: inout Substring) throws(SQLite.Rekeying.Error) in
                try !substring.parseTableConstraint()
            }), let columnName = try parseIdentifier() {
                parseTrivia()
                if columnName == oldPrimaryKey {
                    newSchema.append(
                        """
                        \(columnName.quoted()) TEXT PRIMARY KEY NOT NULL \
                        ON CONFLICT REPLACE DEFAULT (\(uuidFunction.quoted())())
                        """
                    )
                } else if foreignKeys.contains(columnName) {
                    flush()
                    if peek({ !$0.parseColumnConstraint() }),
                        parsed({ (substring: inout Substring) throws(SQLite.Rekeying.Error) in
                            try substring.parseIdentifier()
                        }) != nil
                    {
                        index = startIndex
                        flush()
                        newSchema.append("TEXT")
                    }
                }

                if dropUniqueConstraints, columnName != oldPrimaryKey {
                    if let range = peek({ $0.parseUniqueConstraintRange() }) {
                        newSchema.append(String(base[index..<range.lowerBound]))
                        index = range.upperBound
                    }
                }

                if try parseToNextColumnDefinitionOrTableConstraint(
                    skipIf: columnName == oldPrimaryKey
                ) {
                    break
                }
            }

            while peek({ $0.parseColumnConstraint() }) {
                if try parseToNextColumnDefinitionOrTableConstraint(
                    skipIf: parseKeywords(["PRIMARY", "KEY"])
                        || dropUniqueConstraints && parseKeyword("UNIQUE")
                ) {
                    break
                }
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
                    (substring: inout Substring) throws(SQLite.Rekeying.Error) in
                    try substring.parseBalanced { [",", ")"].contains($0.first) }
                    return substring.startIndex
                })
            else { return nil }

            var constraint = self[..<constraintEndIndex]
            guard
                constraint.parsed({ (substring: inout Substring) throws(SQLite.Rekeying.Error) in
                    try substring.parseBalanced(upTo: { $0.peek { $0.parseKeyword("UNIQUE") } })
                }) != nil
            else { return nil }
            let startIndex = constraint.startIndex
            guard constraint.parseKeyword("UNIQUE") else { return nil }
            if constraint.parseKeywords(["ON", "CONFLICT"]) {
                guard
                    ["ABORT", "FAIL", "IGNORE", "REPLACE", "ROLLBACK"].contains(
                        where: { constraint.parseKeyword($0) }
                    )
                else { return nil }
            }
            return startIndex..<constraint.startIndex
        }

        mutating func parseBalanced(upTo endCharacter: Character = ",") throws(SQLite.Rekeying.Error) {
            try parseBalanced {
                $0.parseTrivia()
                return $0.first == endCharacter
            }
        }

        mutating func parseBalanced(upTo predicate: (inout Substring) throws(SQLite.Rekeying.Error) -> Bool) throws(SQLite.Rekeying.Error) {
            let substring = self
            var parenDepth = 0
            while !isEmpty {
                if parenDepth == 0, try predicate(&self) {
                    return
                }

                switch first {
                case "(":
                    parenDepth += 1
                    _ = popFirst()

                case ")":
                    parenDepth -= 1
                    _ = popFirst()

                case #"""#, "`", "[":
                    _ = try parseIdentifier()

                case "'":
                    _ = popFirst()
                    _ = try parseQuoted("'")

                default:
                    _ = popFirst()
                    continue
                }
            }
            self = substring
            throw .syntax
        }

        mutating func parseTableConstraint() throws(SQLite.Rekeying.Error) -> Bool {
            guard
                parseKeyword("CONSTRAINT")
                    || parseKeywords(["PRIMARY", "KEY"])
                    || parseKeyword("UNIQUE")
                    || parseKeyword("CHECK")
                    || parseKeywords(["FOREIGN", "KEY"])
            else {
                return false
            }
            try parseBalanced { [",", ")"].contains($0.first) }
            return true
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
            guard first == "(" else { return false }
            _ = popFirst()
            return true
        }

        mutating func parseIdentifier() throws(SQLite.Rekeying.Error) -> String? {
            parseTrivia()
            guard let firstCharacter = first else { return nil }
            switch firstCharacter {
            case #"""#, "`", "[":
                _ = popFirst()
                return try parseQuoted(firstCharacter)

            default:
                let identifier = prefix { !$0.isWhitespace && !["(", ")", ","].contains($0) }
                self = dropFirst(identifier.count)
                return identifier.isEmpty ? nil : String(identifier)
            }
        }

        mutating func parseQuoted(_ startDelimiter: Character) throws(SQLite.Rekeying.Error) -> String? {
            let endDelimiter: Character = startDelimiter == "[" ? "]" : startDelimiter
            var identifier = ""
            while let character = popFirst() {
                if character == endDelimiter {
                    guard startDelimiter == endDelimiter, first == startDelimiter else {
                        return identifier
                    }
                    identifier.append(character)
                    _ = popFirst()
                } else {
                    identifier.append(character)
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
            let count = keyword.count
            guard prefix(count).uppercased() == keyword
            else {
                return false
            }
            self = dropFirst(count)
            return true
        }

        @discardableResult
        mutating func parseTrivia() -> String {
            var trivia = ""
            while let next = first {
                if hasPrefix("--") {
                    self = drop { $0 != "\n" && $0 != "\r\n" }
                } else if next.isWhitespace {
                    trivia.append(contentsOf: prefix(while: \.isWhitespace))
                    self = drop(while: \.isWhitespace)
                } else {
                    break
                }
            }
            return trivia
        }
    }
#endif
