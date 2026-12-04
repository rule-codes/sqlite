internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite.Hub {
    /// What one commit published, for the wait that follows it.
    final class Receipt: Sendable {
        let hub: SQLite.Hub
        private let settlements = Mutex<[any SQLite.Settlement]>([])

        init(hub: SQLite.Hub) { self.hub = hub }
    }
}

extension SQLite.Hub.Receipt {
    func add(_ settlement: some SQLite.Settlement) { settlements.withLock { $0.append(settlement) } }

    func take() -> [any SQLite.Settlement] {
        settlements.withLock { settlements in
            defer { settlements = [] }
            return settlements
        }
    }
}
