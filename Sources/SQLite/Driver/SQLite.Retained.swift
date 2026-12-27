#if SQL
    internal import SQLite_SQL
    internal import SQLite_Shims

    extension SQLite {
        @safe
        struct Retained<Object: AnyObject> {
            let pointer: UnsafeMutableRawPointer
        }
    }

    extension SQLite.Retained {
        init(_ object: Object) {
            unsafe self.init(pointer: Unmanaged.passRetained(object).toOpaque())
        }

        private var unmanaged: Unmanaged<Object> { unsafe Unmanaged.fromOpaque(pointer) }

        var object: Object { unsafe unmanaged.takeUnretainedValue() }

        func release() { unsafe unmanaged.release() }

        @unsafe
        static func at(_ pointer: UnsafeMutableRawPointer?) -> Self? {
            unsafe pointer.map { unsafe Self(pointer: $0) }
        }

        @unsafe
        static func registered(_ context: OpaquePointer?) -> Self? { unsafe at(sqlite3_user_data(context)) }
    }
#endif
