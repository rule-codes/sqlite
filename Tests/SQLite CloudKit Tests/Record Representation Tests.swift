#if CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    /// A record's change tag survives its stored representation. Encoded as an integer, the unarchiver refused it as
    /// "not an object", logged a runtime warning for every record read, and dropped the tag.
    extension SQLite.Sync.Archive {
        @Suite(.timeLimit(.minutes(5))) struct Representation {
            static func record() -> CKRecord {
                let record = CKRecord(recordType: "reminders", recordID: CKRecord.ID(recordName: "1:reminders"))
                record._recordChangeTag = 7
                return record
            }

            @Test func `the system fields keep the change tag`() throws {
                let stored = SQLite.Sync.Archive.System(queryOutput: Self.record()).queryBinding
                let decoded = try SQLite.Database().read { connection in
                    try SQL.Expression<SQLite.Sync.Archive.System<CKRecord>>("SELECT \(stored)").fetch.one(connection)
                }
                #expect(decoded?._recordChangeTag == 7)
            }

            @Test func `all fields keep the change tag`() throws {
                let stored = SQLite.Sync.Archive.All(queryOutput: Self.record()).queryBinding
                let decoded = try SQLite.Database().read { connection in
                    try SQL.Expression<SQLite.Sync.Archive.All<CKRecord>>("SELECT \(stored)").fetch.one(connection)
                }
                #expect(decoded?._recordChangeTag == 7)
            }
        }
    }
#endif
