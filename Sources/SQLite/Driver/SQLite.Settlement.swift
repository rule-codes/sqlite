#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite {
        protocol Settlement: Sendable {
            nonisolated(nonsending) func settle() async
            func deliver()
            var isolation: any Actor { get }
            var isAwaited: Bool { get }
        }
    }
#endif
