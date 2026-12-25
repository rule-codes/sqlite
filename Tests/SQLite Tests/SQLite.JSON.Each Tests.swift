#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Suite struct `SQLite.JSON.Each Tests` {
        private typealias Lists = SQLite.JSON.Representation<[String]>
        private typealias Maps = SQLite.JSON.Representation<[String: Int]>
        private typealias Objects = SQLite.JSON.Representation<[Meta]>
        private typealias Named = SQLite.JSON.Representation<[String: Meta]>
        private typealias BinaryLists = SQLite.JSONB.Representation<[String]>
        private typealias BinaryMaps = SQLite.JSONB.Representation<[String: Int]>
        private typealias BinaryObjects = SQLite.JSONB.Representation<[Meta]>
        private typealias BinaryNamed = SQLite.JSONB.Representation<[String: Meta]>

        private static let list = #"'["x","y"]'"#
        private static let map = #"'{"a":1,"b":2}'"#
        private static let objects = #"'[{"author":"k","stars":2}]'"#
        private static let named = #"'{"o":{"author":"k","stars":2}}'"#
        private static let meta = Meta(author: "k", stars: 2)

        private func expression<Value>(_ literal: String, as _: Value.Type = Value.self) -> SQL.Expression<Value> {
            SQL.Expression("\(raw: literal)")
        }

        private func binary<Value>(_ literal: String, as _: Value.Type = Value.self) -> SQL.Expression<Value> {
            SQL.Expression("jsonb(\(raw: literal))")
        }

        @Test func `each gives the elements of a list and the members of a map`() async throws {
            let database = try SQLite.Database()
            let list = expression(Self.list, as: Lists.self)
            let map = expression(Self.map, as: Maps.self)
            let binaryList = binary(Self.list, as: BinaryLists.self)
            let binaryMap = binary(Self.map, as: BinaryMaps.self)
            let optionalList = expression(Self.list, as: Lists?.self)
            let optionalMap = expression(Self.map, as: Maps?.self)
            let optionalBinaryList = binary(Self.list, as: BinaryLists?.self)
            let optionalBinaryMap = binary(Self.map, as: BinaryMaps?.self)
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                for select in [list.json(each: .root), optionalList.json(each: .root)] {
                    #expect(try select.fetch.all(connection).map(\.value) == ["x", "y"])
                }
                for select in [binaryList.jsonb(each: .root), optionalBinaryList.jsonb(each: .root)] {
                    #expect(try select.fetch.all(connection).map(\.value) == ["x", "y"])
                }
                for select in [map.json(each: .root), optionalMap.json(each: .root)] {
                    let rows = try select.fetch.all(connection)
                    #expect(rows.map(\.key) == ["a", "b"])
                    #expect(rows.map(\.value) == [1, 2])
                }
                for select in [binaryMap.jsonb(each: .root), optionalBinaryMap.jsonb(each: .root)] {
                    let rows = try select.fetch.all(connection)
                    #expect(rows.map(\.key) == ["a", "b"])
                    #expect(rows.map(\.value) == [1, 2])
                }
            }
        }

        @Test func `each gives objects as values`() async throws {
            let database = try SQLite.Database()
            let objects = expression(Self.objects, as: Objects.self)
            let named = expression(Self.named, as: Named.self)
            let binaryObjects = binary(Self.objects, as: BinaryObjects.self)
            let binaryNamed = binary(Self.named, as: BinaryNamed.self)
            let optionalObjects = expression(Self.objects, as: Objects?.self)
            let optionalNamed = expression(Self.named, as: Named?.self)
            let optionalBinaryObjects = binary(Self.objects, as: BinaryObjects?.self)
            let optionalBinaryNamed = binary(Self.named, as: BinaryNamed?.self)
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                #expect(try objects.json(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try optionalObjects.json(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try binaryObjects.jsonb(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try optionalBinaryObjects.jsonb(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try named.json(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try optionalNamed.json(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try binaryNamed.jsonb(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try optionalBinaryNamed.jsonb(each: .root).fetch.all(connection).map(\.value) == [Self.meta])
            }
        }

        @Test func `each follows a path into the document`() async throws {
            let database = try SQLite.Database()
            let note = Cards.json
            let binaryNote = Cards.jsonb
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                #expect(try note.json(each: \.tags).fetch.all(connection).map(\.value) == ["x", "y"])
                #expect(try binaryNote.jsonb(each: \.tags).fetch.all(connection).map(\.value) == ["x", "y"])
                #expect(try note.json(each: \.counts).fetch.all(connection).map(\.key) == ["n"])
                #expect(try binaryNote.jsonb(each: \.counts).fetch.all(connection).map(\.value) == [3])
                #expect(try note.json(each: \.history).fetch.all(connection).map(\.value) == [Meta(author: "k", stars: 2)])
                #expect(try binaryNote.jsonb(each: \.history).fetch.all(connection).map(\.value) == [Meta(author: "k", stars: 2)])
            }
        }

        @Test func `a row of each is narrowed by its key and value`() async throws {
            let database = try SQLite.Database()
            let map = expression(Self.map, as: Maps.self)
            let binaryMap = binary(Self.map, as: BinaryMaps.self)
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                let found = try map.json(each: .root).where { $0.key.eq("b") }.fetch.all(connection)
                #expect(found.map(\.value) == [2])
                let other = try binaryMap.jsonb(each: .root).where { $0.value.eq(1) }.fetch.all(connection)
                #expect(other.map(\.key) == ["a"])
            }
        }

        @Test func `each follows a path to a map of objects`() async throws {
            let database = try SQLite.Database()
            let literal = #"'{"books":[],"named":{"o":{"author":"k","stars":2}}}'"#
            let shelf = expression(literal, as: SQLite.JSON.Representation<Shelf>.self)
            let other = binary(literal, as: SQLite.JSONB.Representation<Shelf>.self)
            try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                #expect(try shelf.json(each: \.named).fetch.all(connection).map(\.value) == [Self.meta])
                #expect(try other.jsonb(each: \.named).fetch.all(connection).map(\.value) == [Self.meta])
            }
        }
    }

    extension `SQLite.JSON.Each Tests` {
        @Test func `each has a key and a value and no column that can be written`() {
            typealias Text = SQLite.JSON.Each<Int, String>
            typealias Binary = SQLite.JSONB.Each<Int, String>
            #expect(Text.Columns.writable.isEmpty)
            #expect(Binary.Columns.writable.isEmpty)
            #expect(Text._columnWidth == 2)
            #expect(Binary._columnWidth == 2)
        }
    }
#endif
