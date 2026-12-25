#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite.Hub {
        final class Receipt: Sendable {
            let hub: SQLite.Hub
            // SAFETY: settlements are added from SQLite's synchronous commit hook on the writer's connection and taken after it; no await inside.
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
#endif
