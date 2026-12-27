#if SQL
    extension UnsafeRawBufferPointer {
        @unsafe
        init(start: UnsafeRawPointer?, bytes: Int32) {
            unsafe self.init(start: start, count: Int(Swift.max(0, bytes)))
        }
    }
#endif
