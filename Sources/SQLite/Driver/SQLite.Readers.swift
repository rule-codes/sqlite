#if SQL
    internal import Cardinal
    internal import Path
    internal import SQLite_SQL
    internal import SQLite_Shims
    internal import Synchronization

    extension SQLite {
        final class Readers: Sendable {
            private let path: Path::Path
            private let configuration: SQLite.Configuration
            // SAFETY: a reader connection is leased and released by synchronous calls on any thread that reads; no await inside.
            private let state = Mutex(State())

            init(path: Path::Path, configuration: SQLite.Configuration) {
                self.path = path
                self.configuration = configuration
            }
        }
    }

    extension SQLite.Readers {

        static func slot(path: Path::Path, configuration: SQLite.Configuration) throws(SQLite.Error) -> SQLite.Connection.Slot {
            try SQLite.Connection.Slot(path: path, flags: SQLITE_OPEN_READONLY, journal: .asFound, configuration: configuration)
        }

        func lease() throws(SQLite.Error) -> Lease {
            try state.withLock { state throws(SQLite.Error) in
                guard !state.closed else { throw .closed }
                if let idle = state.load.firstIndex(of: 0) {
                    state.load[idle] += 1
                    return Lease(worker: state.workers[idle], index: idle)
                }
                if state.workers.count < max(1, Int(clamping: configuration.readers)) {
                    let worker = SQLite.Worker(slot: try Self.slot(path: path, configuration: configuration))
                    let index = state.workers.endIndex
                    state.workers.append(worker)
                    state.load.append(1)
                    return Lease(worker: worker, index: index)
                }
                let least = state.load.indices.min { state.load[$0] < state.load[$1] } ?? 0
                state.load[least] += 1
                return Lease(worker: state.workers[least], index: least)
            }
        }

        func release(_ lease: Lease) {
            state.withLock { state in
                if state.load.indices.contains(lease.index) { state.load[lease.index] -= 1 }
            }
        }

        func close() -> [SQLite.Connection.Slot] {
            state.withLock { state in
                state.closed = true
                return state.workers.map(\.slot)
            }
        }
    }
#endif
