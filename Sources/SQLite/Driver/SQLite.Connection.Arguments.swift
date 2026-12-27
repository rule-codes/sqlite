#if SQL
    import Byte
    import IETF_RFC_9562
    internal import ISO_9075_2
    public import SQL
    import SQLite_SQL
    internal import SQLite_Shims
    import Time

    // SAFETY: `arguments` is SQLite's argument array for one function call. It is
    // valid only inside SQLite's callback; every callback calls `reset` with its own
    // array before decoding, and the decoder reads it only during that call.
    extension SQLite.Connection {
        @safe
        struct Arguments: SQL.Query.Decoder {
            let name: String
            var argumentCount: Int32 = 0
            var arguments: UnsafeMutablePointer<OpaquePointer?>?
            var currentIndex: Int32 = 0

            init(name: String) {
                self.name = name
            }
        }
    }

    extension SQLite.Connection.Arguments {
        mutating func reset(argumentCount: Int32, arguments: UnsafeMutablePointer<OpaquePointer?>?) {
            self.argumentCount = argumentCount
            unsafe self.arguments = arguments
            next()
        }

        mutating func next() {
            currentIndex = 0
        }

        private var currentStorage: Int32 {
            currentIndex < argumentCount ? unsafe Self.storage(of: arguments?[Int(currentIndex)]) : SQLITE_NULL
        }

        @unsafe
        private static func storage(of value: OpaquePointer?) -> Int32 {
            unsafe sqlite3_value_type(value)
        }

        @unsafe
        private static func byteCount(of value: OpaquePointer?) -> Int {
            max(0, Int(unsafe sqlite3_value_bytes(value)))
        }

        private mutating func argument<Value>(
            expecting storage: Int32,
            as _: Value.Type,
            _ read: (OpaquePointer?) throws(SQL.Query.Decoding.Error) -> Value
        ) throws(SQL.Query.Decoding.Error) -> Value? {
            guard currentIndex < argumentCount else { throw .missingRequiredColumn }
            defer { currentIndex &+= 1 }
            let value = unsafe arguments?[Int(currentIndex)]
            switch unsafe Self.storage(of: value) {
            case SQLITE_NULL: return nil
            case storage: return unsafe try read(value)

            case let found:
                throw .typeMismatch(
                    expected: """
                        \(Value.self) for argument \(currentIndex) of \(name.debugDescription), \
                        found \(storageClassName(found))
                        """
                )
            }
        }

        mutating func decode(_ columnType: [Byte].Type) throws(SQL.Query.Decoding.Error) -> [Byte]? {
            unsafe try argument(expecting: SQLITE_BLOB, as: [Byte].self) { value in
                guard let blob = unsafe sqlite3_value_blob(value) else { return [] }
                return unsafe [Byte](
                    copying: UnsafeRawBufferPointer(start: blob, count: Self.byteCount(of: value))
                )
            }
        }

        mutating func decode(_ columnType: Double.Type) throws(SQL.Query.Decoding.Error) -> Double? {
            switch currentStorage {
            case SQLITE_INTEGER: try decode(Int64.self).map(Double.init)
            default: unsafe try argument(expecting: SQLITE_FLOAT, as: Double.self) { unsafe sqlite3_value_double($0) }
            }
        }

        mutating func decode(_ columnType: Int64.Type) throws(SQL.Query.Decoding.Error) -> Int64? {
            unsafe try argument(expecting: SQLITE_INTEGER, as: Int64.self) { unsafe sqlite3_value_int64($0) }
        }

        mutating func decode(_ columnType: String.Type) throws(SQL.Query.Decoding.Error) -> String? {
            unsafe try argument(expecting: SQLITE_TEXT, as: String.self) { value in
                unsafe String(
                    decoding: UnsafeBufferPointer(
                        start: sqlite3_value_text(value),
                        count: Self.byteCount(of: value)
                    ),
                    as: UTF8.self
                )
            }
        }

        mutating func decode(_ columnType: Time.Instant.Type) throws(SQL.Query.Decoding.Error) -> Time.Instant? {
            try decode(String.self).map { string throws(SQL.Query.Decoding.Error) in
                do {
                    return try ISO.`9075`.`2`.Literal.instant(string)
                } catch {
                    throw .dataCorrupted("\(string) as a timestamp")
                }
            }
        }

        mutating func decode(_ columnType: IETF.RFC.`9562`.UUID.Type) throws(SQL.Query.Decoding.Error) -> IETF.RFC.`9562`.UUID? {
            try decode(String.self).map { string throws(SQL.Query.Decoding.Error) in
                do {
                    return try IETF.RFC.`9562`.UUID(string)
                } catch {
                    throw .dataCorrupted("\(string) as a UUID")
                }
            }
        }
    }
#endif
