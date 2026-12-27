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

        func lease() throws(SQLite.Error) -> Reader {
            try state.withLock { state throws(SQLite.Error) in
                guard !state.closed else { throw .closed }
                let least = state.readers.min { $0.load.load(ordering: .relaxed) < $1.load.load(ordering: .relaxed) }
                if let least, least.load.load(ordering: .relaxed) == 0 || state.readers.count >= Int(clamping: configuration.readers) {
                    least.load.wrappingAdd(1, ordering: .relaxed)
                    return least
                }
                let reader = Reader(worker: SQLite.Worker(slot: try Self.slot(path: path, configuration: configuration)))
                state.readers.append(reader)
                return reader
            }
        }

        func release(_ reader: Reader) {
            reader.load.wrappingSubtract(1, ordering: .relaxed)
        }

        func close() -> [SQLite.Connection.Slot] {
            state.withLock { state in
                state.closed = true
                return state.readers.map(\.worker.slot)
            }
        }
    }
#endif
