#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_9562
    import ISO_9075_2
    import SQL
    import SQL_Macros
    import SQLite_SQL
    import Testing
    import Time

    @Table
    struct Meta: Codable {
        var author: String
        var stars: Int
    }

    @Table
    struct Card: Codable {
        var title: String
        var subtitle: String?
        @Column(as: SQLite.JSON.Representation<[String]>.self)
        var tags: [String]
        @Column(as: SQLite.JSON.Representation<[String]>?.self)
        var extra: [String]?
        @Column(as: SQLite.JSON.Representation<[Meta]>.self)
        var history: [Meta]
        @Column(as: SQLite.JSON.Representation<[Meta]>?.self)
        var drafts: [Meta]?
        @Column(as: SQLite.JSON.Representation<[String: Int]>.self)
        var counts: [String: Int]
        @Column(as: SQLite.JSON.Representation<[String: Meta]>.self)
        var named: [String: Meta]
        var meta: Meta
        var spare: Meta?
    }

    @Table
    struct Shelf: Codable {
        @Column(as: SQLite.JSON.Representation<[String]>.self)
        var books: [String]
        @Column(as: SQLite.JSON.Representation<[Meta]>?.self)
        var authors: [Meta]?
    }

    @Table
    struct Room: Codable {
        var shelf: Shelf?
    }

    struct Cell: SQL.Query.Decoder {
        var text = "1"

        mutating func decode(_: [Byte].Type) throws(SQL.Query.Decoding.Error) -> [Byte]? { [Byte](repeating: Byte(bitPattern: 1), count: 16) }

        mutating func decode(_: Double.Type) throws(SQL.Query.Decoding.Error) -> Double? { 1 }

        mutating func decode(_: Int64.Type) throws(SQL.Query.Decoding.Error) -> Int64? { 1 }

        mutating func decode(_: String.Type) throws(SQL.Query.Decoding.Error) -> String? { text }

        mutating func decode(_: Time.Instant.Type) throws(SQL.Query.Decoding.Error) -> Time.Instant? { Time.Instant(secondsSinceUnixEpoch: 1) }

        mutating func decode(_: IETF.RFC.`9562`.UUID.Type) throws(SQL.Query.Decoding.Error) -> IETF.RFC.`9562`.UUID? { .dns }
    }

    extension Allocations {
        static var json: SQL.Expression<SQLite.JSON.Representation<Card>> { SQL.Expression("'{}'") }
        static var jsonb: SQL.Expression<SQLite.JSONB.Representation<Card>> { SQL.Expression("jsonb('{}')") }
        static var room: SQL.Expression<SQLite.JSON.Representation<Room>> { SQL.Expression("'{}'") }

        static func column<Value>(_: Value.Type) -> SQL.Expression<Value> { SQL.Expression("value") }

    }
#endif
