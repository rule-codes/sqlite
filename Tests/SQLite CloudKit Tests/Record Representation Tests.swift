#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import Testing

    extension SQLite.Sync.Archive {
        @Suite(.timeLimit(.minutes(5))) struct Representation {
            static func record() -> CKRecord {
                let record = CKRecord(recordType: "reminders", recordID: CKRecord.ID(recordName: "1:reminders"))
                record._recordChangeTag = 7
                return record
            }

            @Test func `the system fields keep the change tag`() throws {
                let stored = SQLite.Sync.Archive.System(output: Self.record()).parameter
                let decoded = try SQLite.Database().read { connection in
                    try SQL.Expression<SQLite.Sync.Archive.System<CKRecord>>("SELECT \(stored)").fetch.one(connection)
                }
                #expect(decoded?._recordChangeTag == 7)
            }

            @Test func `all fields keep the change tag`() throws {
                let stored = SQLite.Sync.Archive.All(output: Self.record()).parameter
                let decoded = try SQLite.Database().read { connection in
                    try SQL.Expression<SQLite.Sync.Archive.All<CKRecord>>("SELECT \(stored)").fetch.one(connection)
                }
                #expect(decoded?._recordChangeTag == 7)
            }
        }
    }
#endif
