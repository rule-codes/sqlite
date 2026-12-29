#if SQL
    import Byte
    import ISO_9075_3
    import Path
    import SQL
    import SQLite
    import SQLite_SQL
    import Synchronization
    import struct File_System.File

    final class Runs: Sendable {
        private let count = Atomic<Int>(0)
    }

    extension Runs {
        var value: Int { count.load(ordering: .relaxed) }

        func add() { count.wrappingAdd(1, ordering: .relaxed) }
    }
#endif
