#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import SQL
    import SQLite
    import SQLite_SQL
    @testable import SQLite_CloudKit
    @_spi(Testing) import SQLite_CloudKit_Test_Support
    import SQLite_Test_Support
    import Testing

    extension SQLite.Sync.Engine.Fixture {
        @Suite(.timeLimit(.minutes(5)))
        @MainActor
        final class `Legacy modification key`: SQLite.Sync.Engine.Fixture, @unchecked Sendable {
            @Test func `a server record that holds only the swiftsqlite_icloud times is applied`() async throws {
                try await userDatabase.userWrite { db in
                    try db.seed {
                        Checklist(id: 1, title: "Personal")
                        Reminder(id: 1, title: "Get milk", remindersListID: 1)
                    }
                }
                try await syncEngine.process(zoneChangesIn: .private)

                let record = try await syncEngine.private.database.record(for: Reminder.recordID(for: 1))
                let current = CKRecord.modification.key
                let legacy = CKRecord.modification.legacy
                for key in record.encryptedValues.allKeys() where key.hasPrefix(current) {
                    record.encryptedValues[legacy + key.dropFirst(current.count)] = record.encryptedValues[key]
                    record.encryptedValues[key] = nil
                }
                record.encryptedValues["title"] = "Get bread"
                record.encryptedValues["\(legacy)_title"] = now + 60
                record.encryptedValues[legacy] = now + 60
                #expect(record.userModificationTime == now + 60)
                #expect(record.encryptedValues[at: "title"] == now + 60)

                try await syncEngine.modifyRecords(scope: .private, saving: [record]).notify()

                let title = try await userDatabase.read { db in
                    try Reminder.find(1).select(\.title).fetch.one(db)
                }
                #expect(title == "Get bread")
            }
        }
    }
#endif
