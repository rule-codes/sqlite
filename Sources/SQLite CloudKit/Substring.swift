#if CloudKit
    #if canImport(CloudKit) && canImport(CryptoKit)
        import SQLite_SQL

        extension Substring {
            mutating func rewriteSchema(
                dropUniqueConstraints: Bool,
                oldPrimaryKey: String?,
                newPrimaryKey: String,
                foreignKeys: [String],
                uuidFunction: String
            ) throws(SQLite.Sync.Migration.Error) -> String {
                var index = startIndex
                var newSchema = ""

                func flush() {
                    newSchema.append(String(base[index..<startIndex]))
                    index = startIndex
                }

                guard parseKeywords(["CREATE", "TABLE"]) else { throw .syntax }
                parseKeywords(["IF", "NOT", "EXISTS"])
                parseTrivia()
                flush()
                guard let tableName = try parseIdentifier() else { throw .syntax }
                newSchema.append("new_\(tableName)".quoted())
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
                ) throws(SQLite.Sync.Migration.Error) -> Bool {
                    guard
                        parsed({ (substring: inout Substring) throws(SQLite.Sync.Migration.Error) in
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
                    removeFirst()
                    return false
                }
                while try peek({ (substring: inout Substring) throws(SQLite.Sync.Migration.Error) in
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
                            parsed({ (substring: inout Substring) throws(SQLite.Sync.Migration.Error) in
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
                removeFirst(count)
                flush()
                return newSchema
            }

            func peek<R, Thrown>(_ body: (inout Self) throws(Thrown) -> R) throws(Thrown) -> R {
                var substring = self
                return try body(&substring)
            }

            /// What `body` parses, or `nil` with this substring as it was when it cannot.
            mutating func parsed<R>(_ body: (inout Self) throws(SQLite.Sync.Migration.Error) -> R) -> R? {
                let substring = self
                do throws(SQLite.Sync.Migration.Error) {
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
                        (substring: inout Substring) throws(SQLite.Sync.Migration.Error) in
                        try substring.parseBalanced { [",", ")"].contains($0.first) }
                        return substring.startIndex
                    })
                else { return nil }

                var constraint = self[..<constraintEndIndex]
                guard
                    constraint.parsed({ (substring: inout Substring) throws(SQLite.Sync.Migration.Error) in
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

            mutating func parseBalanced(upTo endCharacter: Character = ",") throws(SQLite.Sync.Migration.Error) {
                try parseBalanced {
                    $0.parseTrivia()
                    return $0.first == endCharacter
                }
            }

            mutating func parseBalanced(upTo predicate: (inout Substring) throws(SQLite.Sync.Migration.Error) -> Bool) throws(SQLite.Sync.Migration.Error) {
                let substring = self
                var parenDepth = 0
                loop: while !isEmpty {
                    if parenDepth == 0, try predicate(&self) {
                        return
                    }

                    switch first {
                    case "(":
                        parenDepth += 1
                        removeFirst()

                    case ")":
                        parenDepth -= 1
                        removeFirst()

                    case #"""#, "`", "[":
                        _ = try parseIdentifier()

                    case "'":
                        _ = try parseText()

                    case nil:
                        break loop

                    default:
                        removeFirst()
                        continue
                    }
                }
                self = substring
                throw .syntax
            }

            mutating func parseIntegerAffinity() throws(SQLite.Sync.Migration.Error) -> Bool {
                for type in intTypes {
                    guard parseKeyword(type)
                    else { continue }
                    return true
                }
                return false
            }

            mutating func parseTableConstraint() throws(SQLite.Sync.Migration.Error) -> Bool {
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
                removeFirst()
                return true
            }

            mutating func parseText() throws(SQLite.Sync.Migration.Error) -> String? {
                guard first == "'" else { return nil }
                let quote = removeFirst()
                return try parseQuoted(quote)
            }

            mutating func parseIdentifier() throws(SQLite.Sync.Migration.Error) -> String? {
                parseTrivia()
                guard let firstCharacter = first else { return nil }
                switch firstCharacter {
                case #"""#, "`", "[":
                    removeFirst()
                    return try parseQuoted(firstCharacter)

                default:
                    let identifier = prefix { !$0.isWhitespace }
                    removeFirst(identifier.count)
                    return String(identifier)
                }
            }

            mutating func parseQuoted(_ startDelimiter: Character) throws(SQLite.Sync.Migration.Error) -> String? {
                let endDelimiter: Character = startDelimiter == "[" ? "]" : startDelimiter
                var identifier = ""
                while !isEmpty {
                    let character = removeFirst()
                    if character == startDelimiter {
                        guard startDelimiter == endDelimiter, first == startDelimiter else {
                            return identifier
                        }
                        identifier.append(character)
                        removeFirst()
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
                removeFirst(count)
                return true
            }

            @discardableResult
            mutating func parseTrivia() -> String {
                var trivia = ""
                while !isEmpty {
                    if hasPrefix("--") {
                        guard let endIndex = firstIndex(of: "\n")
                        else {
                            removeAll()
                            continue
                        }
                        removeFirst(distance(from: startIndex, to: endIndex))
                        continue
                    } else if let endIndex = firstIndex(where: { !$0.isWhitespace }), endIndex != startIndex {
                        trivia.append(contentsOf: self[..<endIndex])
                        removeFirst(distance(from: startIndex, to: endIndex))
                        continue
                    } else {
                        break
                    }
                }
                return trivia
            }
        }

    #endif

#endif
