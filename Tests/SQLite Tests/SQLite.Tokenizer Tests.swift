#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    private struct Words: SQLite.Tokenizer.`Protocol` {
        static let name = "words"

        let synonyms: [String: String]

        init(arguments: [String]) throws(SQLite.Error) {
            var synonyms: [String: String] = [:]
            for argument in arguments {
                let pair = argument.split(separator: "=")
                guard pair.count == 2 else {
                    throw SQLite.Error(extendedCode: .error, message: "words takes word=other, not \(argument)")
                }
                synonyms[String(pair[0])] = String(pair[1])
            }
            self.synonyms = synonyms
        }

        func tokens(
            in text: String,
            for reason: SQLite.Tokenizer.Reason,
            base: [SQLite.Tokenizer.Token]
        ) throws(SQLite.Error) -> [SQLite.Tokenizer.Token] {
            var tokens: [SQLite.Tokenizer.Token] = []
            var offset = 0
            for part in text.utf8.split(separator: UInt8(ascii: " "), omittingEmptySubsequences: false) {
                let range = offset..<(offset + part.count)
                offset = range.upperBound + 1
                guard !part.isEmpty else { continue }
                let word = String(decoding: part, as: UTF8.self).lowercased()
                tokens.append(SQLite.Tokenizer.Token(word, at: range))
                if let other = synonyms[word] {
                    tokens.append(SQLite.Tokenizer.Token(other, at: range, colocated: true))
                }
            }
            return tokens
        }
    }

    private struct Characters: SQLite.Tokenizer.`Protocol` {
        static let name = "characters"

        init(arguments: [String]) {}

        func tokens(
            in text: String,
            for reason: SQLite.Tokenizer.Reason,
            base: [SQLite.Tokenizer.Token]
        ) -> [SQLite.Tokenizer.Token] {
            var starts = text.utf8.enumerated().filter { $0.element & 0xC0 != 0x80 }.map(\.offset)
            starts.append(text.utf8.count)
            let bytes = Array(text.utf8)
            return zip(starts, starts.dropFirst()).map { start, end in
                SQLite.Tokenizer.Token(String(decoding: bytes[start..<end], as: UTF8.self), at: start..<end)
            }
        }
    }

    private struct Telling: SQLite.Tokenizer.`Protocol` {
        static let name = "telling"

        init(arguments: [String]) {}

        func tokens(
            in text: String,
            for reason: SQLite.Tokenizer.Reason,
            base: [SQLite.Tokenizer.Token]
        ) throws(SQLite.Error) -> [SQLite.Tokenizer.Token] {
            if text == "why" || (text == "später" && reason == .auxiliary) {
                throw SQLite.Error(extendedCode: .error, message: "asked for \(reason)")
            }
            return [SQLite.Tokenizer.Token(text, at: 0..<text.utf8.count)]
        }
    }

    private struct Placed: SQLite.Tokenizer.`Protocol` {
        static let name = "placed"

        let range: Range<Int>

        let colocated: Bool

        init(arguments: [String]) {
            range = (Int(arguments[0]) ?? 0)..<(Int(arguments[1]) ?? 0)
            colocated = arguments.count > 2
        }

        func tokens(
            in text: String,
            for reason: SQLite.Tokenizer.Reason,
            base: [SQLite.Tokenizer.Token]
        ) -> [SQLite.Tokenizer.Token] {
            [SQLite.Tokenizer.Token("x", at: range, colocated: colocated)]
        }
    }

    private struct Folded: SQLite.Tokenizer.`Protocol` {
        static let name = "folded"

        let base: SQLite.Tokenizer.Base?

        init(arguments: [String]) {
            base =
                switch arguments.first {
                case "porter": .porter
                case "ascii": .ascii
                case "trigram": .trigram
                case "wrong": SQLite.Tokenizer.Base("unicode61", arguments: ["remove_diacritics", "9"])
                case "keeping": SQLite.Tokenizer.Base("unicode61", arguments: ["remove_diacritics", "0"])
                case let other?: SQLite.Tokenizer.Base(other)
                case nil: .unicode61
                }
        }

        func tokens(
            in text: String,
            for reason: SQLite.Tokenizer.Reason,
            base: [SQLite.Tokenizer.Token]
        ) -> [SQLite.Tokenizer.Token] {
            base.map { SQLite.Tokenizer.Token($0.text.replacing("ß", with: "ss"), at: $0.range, colocated: $0.colocated) }
        }
    }

    private struct Hiding: SQLite.Function.Scalar {
        typealias Input = Int
        typealias Output = Int

        let name = "fts5"
        let argumentCount: Int? = 1
        let isDeterministic = true

        func invoke(_: inout some SQL.Query.Decoder) throws(ISO.`9075`.`2`.Value.Failure) -> ISO.`9075`.`2`.Value { .int(1) }
    }

    @Table
    private struct Note: SQLite.FTS5 {
        var body: String
    }

    @Suite struct `SQLite.Tokenizer Tests` {
        private static var configuration: SQLite.Configuration {
            var configuration = SQLite.Configuration()
            configuration.prepare { connection throws(ISO.`9075`.`3`.Error) in
                try connection.add(tokenizer: Words.self)
                try connection.add(tokenizer: Characters.self)
                try connection.add(tokenizer: Telling.self)
                try connection.add(tokenizer: Placed.self)
                try connection.add(tokenizer: Folded.self)
            }
            return configuration
        }

        private static func database(_ tokenize: String, _ bodies: [String]) async throws -> SQLite.Database {
            let database = try SQLite.Database(configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"CREATE VIRTUAL TABLE "note" USING fts5("body", tokenize = "\#(tokenize)")"#)
                for body in bodies {
                    try Note.insert { Note(body: body) }.execute(connection)
                }
            }
            return database
        }

        private static func highlights(_ database: SQLite.Database, _ pattern: String) async throws -> [String] {
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try Note.where { $0.match(pattern) }.select { $0.body.highlight("[", "]") }.fetch.all(connection)
            }
        }

        private static func failure(_ work: () async throws -> Void) async -> String {
            do throws(any Swift.Error) {
                try await work()
                return "no error"
            } catch {
                return "\(error)"
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a match is highlighted at the bytes its tokens stand at`() async throws {
            let database = try await Self.database("words", ["Über den Wölken ist es still"])
            #expect(try await Self.highlights(database, "wölken") == ["Über den [Wölken] ist es still"])
            #expect(try await Self.highlights(database, "ÜBER") == ["[Über] den Wölken ist es still"])
        }

        @Test(.timeLimit(.minutes(1)))
        func `a text without spaces is split where the tokenizer says`() async throws {
            let database = try await Self.database("characters", ["私は東京に住む"])
            #expect(try await Self.highlights(database, #""東京""#) == ["私は[東京]に住む"])
        }

        @Test(.timeLimit(.minutes(1)))
        func `a synonym stands at the place of its word`() async throws {
            let database = try await Self.database("words 'auto=wagen'", ["das Auto fährt"])
            #expect(try await Self.highlights(database, "wagen") == ["das [Auto] fährt"])
            #expect(try await Self.highlights(database, #""das wagen fährt""#) == ["[das Auto fährt]"])
        }

        @Test(.timeLimit(.minutes(1)), arguments: [("why", "query"), ("why*", "prefix")])
        func `the reason a query is split reaches the tokenizer`(pattern: String, reason: String) async throws {
            let database = try await Self.database("telling", ["früher"])
            let failure = await Self.failure { _ = try await Self.highlights(database, pattern) }
            #expect(failure.contains("asked for \(reason)"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `the reason a document and an auxiliary function split reaches the tokenizer`() async throws {
            let inserted = await Self.failure { _ = try await Self.database("telling", ["why"]) }
            #expect(inserted.contains("asked for document"))
            let database = try await Self.database("telling", ["später"])
            let highlighted = await Self.failure { _ = try await Self.highlights(database, "später") }
            #expect(highlighted.contains("asked for auxiliary"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `every connection of a database file has the tokenizer, the readers too`() async throws {
            var configuration = Self.configuration
            configuration.readers = 2
            let database = try SQLite.Database(path: Scratch.path(), configuration: configuration)
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try connection.execute(script: #"CREATE VIRTUAL TABLE "note" USING fts5("body", tokenize = "words")"#)
                try Note.insert { Note(body: "Grüße aus Köln") }.execute(connection)
            }
            async let first = Self.highlights(database, "köln")
            async let second = Self.highlights(database, "grüße")
            #expect(try await first == ["Grüße aus [Köln]"])
            #expect(try await second == ["[Grüße] aus Köln"])
        }

        @Test(.timeLimit(.minutes(1)))
        func `a table that names a tokenizer no one registered is refused`() async throws {
            let database = try SQLite.Database()
            let failure = await Self.failure {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(script: #"CREATE VIRTUAL TABLE "note" USING fts5("body", tokenize = "words")"#)
                }
            }
            #expect(failure.contains("no such tokenizer: words"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `arguments the tokenizer refuses reach the caller`() async throws {
            let failure = await Self.failure { _ = try await Self.database("words stray", []) }
            #expect(failure.contains("words takes word=other, not stray"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `unicode61 is wrapped and each of its tokens folded`() async throws {
            let database = try await Self.database("folded", ["Die Straße, naïve!"])
            #expect(try await Self.highlights(database, "strasse") == ["Die [Straße], naïve!"])
            #expect(try await Self.highlights(database, "naive") == ["Die Straße, [naïve]!"])
        }

        @Test(.timeLimit(.minutes(1)))
        func `a wrapped tokenizer takes its own arguments`() async throws {
            let database = try await Self.database("folded keeping", ["naïve"])
            #expect(try await Self.highlights(database, "naive") == [])
            #expect(try await Self.highlights(database, "naïve") == ["[naïve]"])
        }

        @Test(.timeLimit(.minutes(1)), arguments: [("porter", "walking", "walks"), ("ascii", "Über WALK", "walk"), ("trigram", "Fußweg", "ußw")])
        func `porter, ascii and trigram are wrapped`(base: String, body: String, pattern: String) async throws {
            let database = try await Self.database("folded \(base)", [body])
            let highlighted = try await Self.highlights(database, pattern)
            #expect(highlighted.count == 1)
            #expect(highlighted.first?.replacing("[", with: "").replacing("]", with: "") == body)
            #expect(highlighted.first?.contains("[") == true)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a wrapped tokenizer that FTS5 does not have is refused`() async throws {
            let failure = await Self.failure { _ = try await Self.database("folded nothing", []) }
            #expect(failure.contains("FTS5 has no tokenizer named nothing"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a wrapped tokenizer that refuses its arguments is refused`() async throws {
            let failure = await Self.failure { _ = try await Self.database("folded wrong", []) }
            #expect(failure.contains(#"the tokenizer unicode61 refused the arguments ["remove_diacritics", "9"]"#))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a text that is not UTF-8 is refused`() async throws {
            let database = try await Self.database("words", [])
            let failure = await Self.failure {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try connection.execute(script: #"INSERT INTO "note" VALUES (CAST(x'ff' AS TEXT))"#)
                }
            }
            #expect(failure.contains("the text to tokenize is not UTF-8"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a connection whose function fts5 is another one takes no tokenizer`() async throws {
            let database = try SQLite.Database()
            let failure = await Self.failure {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    connection.add(function: Hiding())
                    try connection.add(tokenizer: Words.self)
                }
            }
            #expect(failure.contains("this SQLite has no FTS5"))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a token may end with its text`() async throws {
            let database = try await Self.database("placed 2 2", ["é"])
            #expect(try await Self.highlights(database, "é").count == 1)
        }

        @Test(
            .timeLimit(.minutes(1)),
            arguments: [
                ("placed 0 99", "é", "outside the text"),
                ("placed '-1' 1", "é", "outside the text"),
                ("placed 0 1", "é", "cuts a character"),
                ("placed 1 2", "é", "cuts a character"),
                ("placed 0 2 colocated", "é", "no token to stand with"),
            ]
        )
        func `a range outside the text or inside a character is refused`(
            tokenize: String,
            body: String,
            reason: String
        ) async throws {
            let failure = await Self.failure { _ = try await Self.database(tokenize, [body]) }
            #expect(failure.contains(reason))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a connection still works after a tokenizer failed`() async throws {
            let database = try await Self.database("telling", [])
            let failure = await Self.failure {
                try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                    try Note.insert { Note(body: "why") }.execute(connection)
                }
            }
            #expect(failure.contains("asked for document"))
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try Note.insert { Note(body: "Öl") }.execute(connection)
            }
            #expect(try await Self.highlights(database, "Öl") == ["[Öl]"])
        }
    }
#endif
