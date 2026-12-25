#if SQL
    internal import Byte
    import SQLite_SQL

    extension Swift.Array where Element == Byte {
        @unsafe
        init(copying raw: UnsafeRawBufferPointer) {
            self = unsafe Swift.Array(unsafeUninitializedCapacity: raw.count) { buffer, count in
                unsafe UnsafeMutableRawBufferPointer(buffer).copyMemory(from: raw)
                count = raw.count
            }
        }
    }
#endif
