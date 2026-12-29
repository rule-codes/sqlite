#if SQL
    import Byte
    import ISO_9075_3
    import Path
    import SQL
    import SQLite
    import SQLite_SQL
    import Synchronization
    import struct File_System.File

    enum Kept {
    }

    extension Kept {
        static let last = Atomic<Int>(0)
    }
#endif
