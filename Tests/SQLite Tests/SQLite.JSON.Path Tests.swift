#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    struct Meta: Codable, Equatable {
        var author: String
        var stars: Int
    }

    @Table
    struct Card: Codable, Equatable {
        var title: String
        var subtitle: String?
        var score: Int?
        @Column(as: SQLite.JSON.Representation<[String]>.self)
        var tags: [String]
        @Column(as: SQLite.JSON.Representation<[String]>?.self)
        var extra: [String]?
        @Column(as: SQLite.JSON.Representation<[Meta]>.self)
        var history: [Meta]
        @Column(as: SQLite.JSON.Representation<[String: Int]>.self)
        var counts: [String: Int]
        var meta: Meta
        var spare: Meta?
    }

    @Table
    struct Shelf: Codable, Equatable {
        @Column(as: SQLite.JSON.Representation<[String]>.self)
        var books: [String]
        @Column(as: SQLite.JSON.Representation<[Meta]>?.self)
        var authors: [Meta]?
        @Column(as: SQLite.JSON.Representation<[String: Meta]>.self)
        var named: [String: Meta]
    }

    @Table
    struct Room: Codable, Equatable {
        var shelf: Shelf?
    }

    @Table
    struct Odd: Codable, Equatable {
        @Column("a\"b\\c") var value: String
    }

    enum Cards {
        static let text =
            #"{"title":"a","subtitle":"b","score":1,"tags":["x","y"],"extra":["z"],"history":[{"author":"k","stars":2}],"counts":{"n":3},"meta":{"author":"m","stars":4},"spare":{"author":"s","stars":5}}"#
        static var json: SQL.Expression<SQLite.JSON.Representation<Card>> { SQL.Expression("\(bind: text)") }
        static var jsonb: SQL.Expression<SQLite.JSONB.Representation<Card>> { SQL.Expression("jsonb(\(bind: text))") }

        static func answer(_ fragment: ISO.`9075`.`2`.Fragment) async throws -> String? {
            let database = try SQLite.Database()
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT \(fragment)", as: String?.self).fetch.one(connection).flatMap(\.self)
            }
        }

        static func document(_ expression: some SQL.Query.Expression) async throws -> String? {
            try await answer("json(\(expression.fragment))")
        }

        static func changed(_ from: String, _ to: String) -> String {
            text.replacing(from, with: to)
        }
    }

    @Suite struct `SQLite.JSON.Path Tests` {
        @Test func `a member is extracted by its path, also through an optional group`() async throws {
            #expect(try await Cards.answer(Cards.json.json(extract: \.meta.author).fragment) == "m")
            #expect(try await Cards.answer(Cards.json.json(extract: \.spare.author).fragment) == "s")
            #expect(try await Cards.answer(Cards.jsonb.jsonb(extract: \.meta.author).fragment) == "m")
            #expect(try await Cards.answer(Cards.jsonb.jsonb(extract: \.spare.author).fragment) == "s")
            #expect(try await Cards.document(Cards.json.json(extract: \.tags)) == #"["x","y"]"#)
            #expect(try await Cards.document(Cards.jsonb.jsonb(extract: \.tags)) == #"["x","y"]"#)
        }

        @Test func `a set writes the member at its path`() async throws {
            let expected = Cards.changed(#""title":"a""#, #""title":"t""#)
            #expect(try await Cards.document(Cards.json.json(set: \.title, "t")) == expected)
            #expect(try await Cards.document(Cards.jsonb.jsonb(set: \.title, "t")) == expected)
            let chained = expected.replacing(#""author":"m""#, with: #""author":"n""#)
            #expect(try await Cards.document(Cards.json.json(set: \.title, "t").json(set: \.meta.author, "n")) == chained)
            #expect(try await Cards.document(Cards.jsonb.jsonb(set: \.title, "t").jsonb(set: \.meta.author, "n")) == chained)
        }

        @Test func `an insert adds only an absent member`() async throws {
            #expect(try await Cards.document(Cards.json.json(insert: \.subtitle, "c")) == Cards.text)
            #expect(try await Cards.document(Cards.jsonb.jsonb(insert: \.subtitle, "c")) == Cards.text)
            #expect(try await Cards.document(Cards.json.json(insert: \.subtitle, "c").json(insert: \.score, 9)) == Cards.text)
            #expect(try await Cards.document(Cards.jsonb.jsonb(insert: \.subtitle, "c").jsonb(insert: \.score, 9)) == Cards.text)
        }

        @Test func `an append adds to the end of an array`() async throws {
            let tag = Cards.changed(#""tags":["x","y"]"#, #""tags":["x","y","w"]"#)
            #expect(try await Cards.document(Cards.json.json(append: \.tags, "w")) == tag)
            #expect(try await Cards.document(Cards.jsonb.jsonb(append: \.tags, "w")) == tag)
            let extra = Cards.changed(#""extra":["z"]"#, #""extra":["z","w"]"#)
            #expect(try await Cards.document(Cards.json.json(append: \.extra, "w")) == extra)
            #expect(try await Cards.document(Cards.jsonb.jsonb(append: \.extra, "w")) == extra)
            let both = tag.replacing(#""extra":["z"]"#, with: #""extra":["z","w"]"#)
            #expect(try await Cards.document(Cards.json.json(append: \.tags, "w").json(append: \.extra, "w")) == both)
            #expect(try await Cards.document(Cards.jsonb.jsonb(append: \.tags, "w").jsonb(append: \.extra, "w")) == both)
        }

        @Test func `an element that is an object is appended as JSON`() async throws {
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let history = Cards.changed(#""stars":2}]"#, #""stars":2},{"author":"q","stars":1}]"#)
            #expect(try await Cards.document(Cards.json.json(append: \.history, entry)) == history)
            #expect(try await Cards.document(Cards.jsonb.jsonb(append: \.history, entry)) == history)
            let both = history.replacing(#""tags":["x","y"]"#, with: #""tags":["x","y","w"]"#)
            #expect(try await Cards.document(Cards.json.json(append: \.tags, "w").json(append: \.history, entry)) == both)
            #expect(try await Cards.document(Cards.jsonb.jsonb(append: \.tags, "w").jsonb(append: \.history, entry)) == both)
        }

        @Test func `an append at the root of a list adds to its end`() async throws {
            let list: SQL.Expression<SQLite.JSON.Representation<[String]>> = SQL.Expression(#"'["x"]'"#)
            let binary: SQL.Expression<SQLite.JSONB.Representation<[String]>> = SQL.Expression(#"jsonb('["x"]')"#)
            #expect(try await Cards.document(list.json(append: "y")) == #"["x","y"]"#)
            #expect(try await Cards.document(binary.jsonb(append: "y")) == #"["x","y"]"#)
            #expect(try await Cards.document(list.json(append: "y").json(append: "z")) == #"["x","y","z"]"#)
            #expect(try await Cards.document(binary.jsonb(append: "y").jsonb(append: "z")) == #"["x","y","z"]"#)
        }

        @Test func `an append at the root of a list of objects adds the object`() async throws {
            let list: SQL.Expression<SQLite.JSON.Representation<[Meta]>> = SQL.Expression("'[]'")
            let binary: SQL.Expression<SQLite.JSONB.Representation<[Meta]>> = SQL.Expression("jsonb('[]')")
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let other = SQLite.JSONB.Representation(output: Meta(author: "q", stars: 1))
            let one = #"[{"author":"q","stars":1}]"#
            let two = #"[{"author":"q","stars":1},{"author":"q","stars":1}]"#
            #expect(try await Cards.document(list.json(append: entry)) == one)
            #expect(try await Cards.document(binary.jsonb(append: other)) == one)
            #expect(try await Cards.document(list.json(append: entry).json(append: entry)) == two)
            #expect(try await Cards.document(binary.jsonb(append: other).jsonb(append: other)) == two)
        }

        @Test func `a remove takes out an optional member or an element`() async throws {
            let subtitle = Cards.changed(#""subtitle":"b","#, "")
            #expect(try await Cards.document(Cards.json.json(remove: \.subtitle)) == subtitle)
            #expect(try await Cards.document(Cards.jsonb.jsonb(remove: \.subtitle)) == subtitle)
            let tag = Cards.changed(#""tags":["x","y"]"#, #""tags":["y"]"#)
            #expect(try await Cards.document(Cards.json.json(remove: \.tags[0])) == tag)
            #expect(try await Cards.document(Cards.jsonb.jsonb(remove: \.tags[0])) == tag)
            let both = subtitle.replacing(#""score":1,"#, with: "")
            #expect(try await Cards.document(Cards.json.json(remove: \.subtitle).json(remove: \.score)) == both)
            #expect(try await Cards.document(Cards.jsonb.jsonb(remove: \.subtitle).jsonb(remove: \.score)) == both)
            let elements = Cards.changed(#""tags":["x","y"]"#, #""tags":[]"#)
            #expect(try await Cards.document(Cards.json.json(remove: \.tags[0]).json(remove: \.tags[0])) == elements)
            #expect(try await Cards.document(Cards.jsonb.jsonb(remove: \.tags[0]).jsonb(remove: \.tags[0])) == elements)
        }

        @Test func `a replace writes only a member that is there`() async throws {
            let subtitle = Cards.changed(#""subtitle":"b""#, #""subtitle":"c""#)
            #expect(try await Cards.document(Cards.json.json(replace: \.subtitle, "c")) == subtitle)
            #expect(try await Cards.document(Cards.jsonb.jsonb(replace: \.subtitle, "c")) == subtitle)
            let tag = Cards.changed(#""tags":["x","y"]"#, #""tags":["w","y"]"#)
            #expect(try await Cards.document(Cards.json.json(replace: \.tags[0], "w")) == tag)
            #expect(try await Cards.document(Cards.jsonb.jsonb(replace: \.tags[0], "w")) == tag)
            let spare = Cards.changed(#""author":"s""#, #""author":"r""#)
            #expect(try await Cards.document(Cards.json.json(replace: \.spare.author, "r")) == spare)
            #expect(try await Cards.document(Cards.jsonb.jsonb(replace: \.spare.author, "r")) == spare)
        }

        @Test func `replaces chain over optional members, elements and members of optional groups`() async throws {
            let expected = Cards.changed(#""subtitle":"b""#, #""subtitle":"c""#)
                .replacing(#""tags":["x","y"]"#, with: #""tags":["w","y"]"#)
                .replacing(#""author":"s""#, with: #""author":"r""#)
            let json = Cards.json.json(replace: \.subtitle, "c")
                .json(replace: \.subtitle, "c")
                .json(replace: \.tags[0], "w")
                .json(replace: \.spare.author, "r")
            let jsonb = Cards.jsonb.jsonb(replace: \.subtitle, "c")
                .jsonb(replace: \.subtitle, "c")
                .jsonb(replace: \.tags[0], "w")
                .jsonb(replace: \.spare.author, "r")
            #expect(try await Cards.document(json) == expected)
            #expect(try await Cards.document(jsonb) == expected)
        }

        @Test func `a splice puts an element before the one at its position`() async throws {
            let tag = Cards.changed(#""tags":["x","y"]"#, #""tags":["x","w","y"]"#)
            #expect(try await Cards.document(Cards.json.json(splice: \.tags[1], "w")) == tag)
            #expect(try await Cards.document(Cards.jsonb.jsonb(splice: \.tags[1], "w")) == tag)
            let two = Cards.changed(#""tags":["x","y"]"#, #""tags":["x","v","w","y"]"#)
            #expect(try await Cards.document(Cards.json.json(splice: \.tags[1], "w").json(splice: \.tags[1], "v")) == two)
            #expect(try await Cards.document(Cards.jsonb.jsonb(splice: \.tags[1], "w").jsonb(splice: \.tags[1], "v")) == two)
        }

        @Test func `the length of an array is counted, and is null where the array is absent`() async throws {
            let list: SQL.Expression<SQLite.JSON.Representation<[String]>> = SQL.Expression(#"'["x","y"]'"#)
            let database = try SQLite.Database()
            let counts = [
                list.json(count: .root).fragment,
                Cards.json.json(count: \.tags).fragment,
                Cards.json.json(count: \.extra).fragment,
            ]
            let room: SQL.Expression<SQLite.JSON.Representation<Room>> = SQL.Expression(#"'{"shelf":{"books":["b"]}}'"#)
            let empty: SQL.Expression<SQLite.JSON.Representation<Room>> = SQL.Expression("'{}'")
            #expect(try await Cards.answer("CAST(\(room.json(count: \.shelf.books).fragment) AS TEXT)") == "1")
            #expect(try await Cards.answer("CAST(\(empty.json(count: \.shelf.books).fragment) AS TEXT)") == nil)
            for (count, expected) in zip(counts, [2, 2, 1]) {
                let answer = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql("SELECT \(count)", as: Int.self).fetch.one(connection)
                }
                #expect(answer == expected)
            }
        }

        @Test func `an object is appended to an optional list, and objects are read from a map at a path`() async throws {
            let shelf: SQL.Expression<SQLite.JSON.Representation<Shelf>> = SQL.Expression(#"'{"books":[],"authors":[],"named":{}}'"#)
            let binary: SQL.Expression<SQLite.JSONB.Representation<Shelf>> = SQL.Expression(#"jsonb('{"books":[],"authors":[],"named":{}}')"#)
            let entry = SQLite.JSON.Representation(output: Meta(author: "q", stars: 1))
            let expected = #"{"books":[],"authors":[{"author":"q","stars":1}],"named":{}}"#
            #expect(try await Cards.document(shelf.json(append: \.authors, entry)) == expected)
            #expect(try await Cards.document(binary.jsonb(append: \.authors, entry)) == expected)
            let books = #"{"books":["b"],"authors":[{"author":"q","stars":1}],"named":{}}"#
            #expect(try await Cards.document(shelf.json(append: \.books, "b").json(append: \.authors, entry)) == books)
            #expect(try await Cards.document(binary.jsonb(append: \.books, "b").jsonb(append: \.authors, entry)) == books)
        }

        @Test func `members of an optional object are reached and elements of an optional list`() async throws {
            #expect(try await Cards.answer(Cards.json.json(extract: \.extra[0]).fragment) == "z")
            let shelf: SQL.Expression<SQLite.JSON.Representation<Room>> = SQL.Expression(
                #"'{"shelf":{"books":["b"],"authors":[{"author":"k","stars":2}],"named":{}}}'"#
            )
            #expect(try await Cards.document(shelf.json(extract: \.shelf.books)) == #"["b"]"#)
            #expect(try await Cards.document(shelf.json(extract: \.shelf.authors[0])) == #"{"author":"k","stars":2}"#)
        }

        @Test func `a member of an optional document is extracted`() async throws {
            let document: SQL.Expression<SQLite.JSON.Representation<Card>?> = SQL.Expression("\(bind: Cards.text)")
            let binary: SQL.Expression<SQLite.JSONB.Representation<Card>?> = SQL.Expression("jsonb(\(bind: Cards.text))")
            #expect(try await Cards.answer(document.json(extract: \.title).fragment) == "a")
            #expect(try await Cards.answer(binary.jsonb(extract: \.title).fragment) == "a")
        }

        @Test func `a member of a stored binary document is read in a selection as text`() async throws {
            let database = try SQLite.Database()
            let answers = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "meta" ("author" TEXT, "stars" INTEGER)"#).execute(connection)
                try #sql(#"INSERT INTO "meta" VALUES ('k', 2)"#).execute(connection)
                let document: SQL.Expression<SQLite.JSONB.Representation<Card>> = SQL.Expression("jsonb(\(bind: Cards.text))")
                return try Meta.select { _ in document.jsonb(extract: \.tags) }.fetch.all(connection)
            }
            #expect(answers == [["x", "y"]])
        }
    }

    extension `SQLite.JSON.Path Tests` {
        @Test func `an index reaches an element that is itself a list`() async throws {
            let lists: SQL.Expression<SQLite.JSON.Representation<[[String]]>> = SQL.Expression(#"'[["x"],["y","z"]]'"#)
            #expect(try await Cards.document(lists.json(extract: \.[1])) == #"["y","z"]"#)
        }

        @Test func `a changed binary document is selected as the value it holds`() async throws {
            let database = try SQLite.Database()
            let binary: SQL.Expression<SQLite.JSONB.Representation<Meta>> = SQL.Expression(#"jsonb('{"author":"m","stars":4}')"#)
            let changed = try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "meta" ("author" TEXT NOT NULL, "stars" INTEGER NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "meta" VALUES ('a', 1)"#).execute(connection)
                return try Meta.select { _ in binary.jsonb(set: \.author, "n") }.fetch.one(connection)
            }
            #expect(changed == Meta(author: "n", stars: 4))
        }

        @Test func `a member whose name holds a quote or a backslash is found`() async throws {
            let odd: SQL.Expression<SQLite.JSON.Representation<Odd>> = SQL.Expression(#"'{"a\"b\\c":"v"}'"#)
            let extracted = odd.json(extract: \.value).fragment
            #expect(try SQLite().inline(extracted).contains(#"$."a\"b\\c""#))
            #expect(try await Cards.answer(extracted) == "v")
        }
    }
#endif
