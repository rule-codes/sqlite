#if SQL
    import ISO_9075_3
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Testing

    @Table
    struct Parcel: Codable, Equatable {
        let id: Int
        @Column("sent_to") var recipient: String
    }

    @Table
    struct Envelope: Equatable {
        let id: Int
        @Column("sent_to") var recipient: String
    }

    extension Envelope: Codable {}

    extension Envelope.Draft: Codable, Equatable {}

    @Selection
    struct Destination: Codable, Equatable {
        @Column("street_name") var street: String
        @Column("post_code") var code: String?
    }

    @Table
    struct Depot {
        let id: Int
        var destination: Destination
    }

    @Table
    enum Contact: Codable, Equatable {
        @Column("phone_number") case phone(String)
        @Column("mail_address") case mail(address: String)
    }

    @Table
    struct Keyed: Codable, Equatable {
        let id: Int
        @Column("sent_to") var recipient: String

        enum CodingKeys: String, CodingKey {
            case id
            case recipient = "sent_to"
        }
    }

    @Suite struct `SQLite.JSON.Representation Tests` {
        private static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"CREATE TABLE "parcel" ("id" INTEGER PRIMARY KEY, "sent_to" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "parcel" VALUES (1, 'b'), (2, 'a')"#).execute(connection)
                try #sql(#"CREATE TABLE "envelope" ("id" INTEGER PRIMARY KEY, "sent_to" TEXT NOT NULL)"#).execute(connection)
                try #sql(#"INSERT INTO "envelope" VALUES (1, 'b')"#).execute(connection)
                try #sql(#"CREATE TABLE "depot" ("id" INTEGER PRIMARY KEY, "street_name" TEXT NOT NULL, "post_code" TEXT)"#).execute(connection)
                try #sql(#"INSERT INTO "depot" VALUES (1, 'x', '9'), (2, 'y', NULL)"#).execute(connection)
                try #sql(#"CREATE TABLE "contact" ("phone_number" TEXT, "mail_address" TEXT)"#).execute(connection)
                try #sql(#"INSERT INTO "contact" VALUES ('1', NULL), (NULL, 'm')"#).execute(connection)
            }
            return database
        }

        @Test func `a row and a group of rows are read from their own JSON`() async throws {
            let database = try await Self.database()
            let (one, many, extended) = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Parcel.select { $0.json }.fetch.all(connection),
                    try Parcel.select { $0.json(group: .kept) }.fetch.all(connection),
                    try Envelope.select { $0.json }.fetch.all(connection)
                )
            }
            #expect(one == [Parcel(id: 1, recipient: "b"), Parcel(id: 2, recipient: "a")])
            #expect(many == [[Parcel(id: 1, recipient: "b"), Parcel(id: 2, recipient: "a")]])
            #expect(extended == [Envelope(id: 1, recipient: "b")])
        }

        @Test func `the columns of a group are read from their own JSON`() async throws {
            let database = try await Self.database()
            let destinations = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    #"SELECT json_object('street_name', "street_name", 'post_code', "post_code") FROM "depot""#,
                    as: SQLite.JSON.Representation<Destination>.self
                ).fetch.all(connection)
            }
            #expect(destinations == [Destination(street: "x", code: "9"), Destination(street: "y", code: nil)])
        }

        @Test func `an enum table is read from its own JSON`() async throws {
            let database = try await Self.database()
            let (one, many) = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try Contact.select { $0.json }.fetch.all(connection),
                    try Contact.select { $0.json(group: .kept) }.fetch.all(connection)
                )
            }
            #expect(one == [.phone("1"), .mail(address: "m")])
            #expect(many == [[.phone("1"), .mail(address: "m")]])
        }

        @Test func `coding keys of its own are kept`() async throws {
            let database = try await Self.database()
            let rows = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(#"SELECT json_object('id', "id", 'sent_to', "sent_to") FROM "parcel""#, as: SQLite.JSON.Representation<Keyed>.self)
                    .fetch.all(connection)
            }
            #expect(rows == [Keyed(id: 1, recipient: "b"), Keyed(id: 2, recipient: "a")])
        }

        @Test func `a draft is read from the JSON of its columns`() async throws {
            let database = try await Self.database()
            let drafts = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql(
                    #"SELECT json_object('id', "id", 'sent_to', "sent_to") FROM "envelope""#,
                    as: SQLite.JSON.Representation<Envelope.Draft>.self
                ).fetch.all(connection)
            }
            #expect(drafts == [Envelope.Draft(Envelope(id: 1, recipient: "b"))])
        }

        @Test func `a stored JSON value holds the column names and is read back`() async throws {
            let database = try await Self.database()
            let contact = SQLite.JSON.Representation(output: Contact.mail(address: "m"))
            let parcel = SQLite.JSON.Representation(output: Parcel(id: 1, recipient: "b"))
            let (contacts, parcels) = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                (
                    try #sql("SELECT \(contact)", as: String.self).fetch.all(connection),
                    try #sql("SELECT \(parcel)", as: String.self).fetch.all(connection)
                )
            }
            #expect(contacts == [#"{"mail_address":"m"}"#])
            #expect(parcels == [#"{"id":1,"sent_to":"b"}"#])
            let read = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                try #sql("SELECT \(contact)", as: SQLite.JSON.Representation<Contact>.self).fetch.all(connection)
            }
            #expect(read == [.mail(address: "m")])
        }

        @Test func `a value that JSON cannot write is refused where it is bound`() {
            let parameter = SQLite.JSON.Representation(output: [Double.nan]).parameter
            #expect(throws: ISO.`9075`.`2`.Value.Failure.self) { try SQLite().literal(parameter) }
        }

        @Test func `text that is not the JSON of its type is refused with the text`() async throws {
            let database = try await Self.database()
            await #expect {
                _ = try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try #sql("SELECT '[1'", as: SQLite.JSON.Representation<[Int]>.self).fetch.one(connection)
                }
            } throws: {
                "\($0)".contains("[1 as JSON Array<Int>")
            }
        }
    }
#endif
