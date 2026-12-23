import ISO_9075_Call_Level_Interface
import SQLite_SQL
import Testing

@testable import SQLite

@Suite struct `SQLite.Tokenizer Tests` {
    @Test(.timeLimit(.minutes(1)))
    func `FTS5 gives its API`() async throws {
        let database = try SQLite.Database()
        let reached = try await database.read { connection throws(ISO.`9075`.Error) in
            unsafe connection.core.fts5 != nil
        }
        #expect(reached)
    }
}
