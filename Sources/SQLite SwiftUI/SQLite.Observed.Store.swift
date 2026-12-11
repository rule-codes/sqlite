#if Observation && canImport(SwiftUI)
    public import ISO_9075_Call_Level_Interface
    public import SQLite
    public import SQLite_SQL
    public import SwiftUI

    extension SQLite.Observed.Store {
        @discardableResult
        public func load(
            _ request: some SQLite.Request<Value>,
            database: SQLite.Database,
            animation: Animation?
        ) async throws(ISO.`9075`.Error) -> SQLite.Observed.Subscription {
            try await load(request, database: database, scheduling: .animation(animation))
        }
    }
#endif
