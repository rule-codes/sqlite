internal import ISO_9075_Call_Level_Interface
internal import SQL
internal import SQLite_SQL

extension SQLite {
    actor Listener {}
}

extension SQLite.Listener {
    func forward(_ lease: SQLite.Observation<Void>.Lease, into continuation: AsyncStream<Void>.Continuation) async {
        while let element = await lease.subscription.next(isolation: self) {
            if case .success = element { continuation.yield(()) }
        }
        continuation.finish()
    }
}
