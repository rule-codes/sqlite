import Byte
import IETF_RFC_4122
internal import ISO_9075_Foundation
public import SQL
import SQLite_SQL
internal import SQLite_Shims
import Time

// SAFETY: `arguments` is SQLite's argument array for one function call. It is
// valid only inside SQLite's callback; every callback calls `reset` with its own
// array before decoding, and the decoder reads it only during that call.
extension SQLite.Connection {
    /// The arguments of one call of a function the connection added, decoded in order.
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
        self.currentIndex = 0
    }

    mutating func next() {
        currentIndex = 0
    }

    private var currentStorage: Int32 {
        currentIndex < argumentCount
            ? unsafe sqlite3_value_type(arguments?[Int(currentIndex)])
            : SQLITE_NULL
    }

    private mutating func argument<Value>(
        expecting storage: Int32,
        as _: Value.Type,
        _ read: (OpaquePointer?) throws(SQL.Query.Decoding.Error) -> Value
    ) throws(SQL.Query.Decoding.Error) -> Value? {
        guard currentIndex < argumentCount else { throw .missingRequiredColumn }
        defer { currentIndex += 1 }
        let value = unsafe arguments?[Int(currentIndex)]
        switch unsafe sqlite3_value_type(value) {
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
                copying: UnsafeRawBufferPointer(start: blob, count: Int(sqlite3_value_bytes(value)))
            )
        }
    }

    mutating func decode(_ columnType: Bool.Type) throws(SQL.Query.Decoding.Error) -> Bool? {
        try decode(Int64.self).map { $0 != 0 }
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
                    count: Int(sqlite3_value_bytes(value))
                ),
                as: UTF8.self
            )
        }
    }

    mutating func decode(_ columnType: UInt64.Type) throws(SQL.Query.Decoding.Error) -> UInt64? {
        try decode(Int64.self).map { value throws(SQL.Query.Decoding.Error) in
            guard let unsigned = UInt64(exactly: value) else { throw .overflow("\(value) as UInt64") }
            return unsigned
        }
    }

    mutating func decode(_ columnType: Time.Instant.Type) throws(SQL.Query.Decoding.Error) -> Time.Instant? {
        try decode(String.self).map { string throws(SQL.Query.Decoding.Error) in
            do {
                return try ISO.`9075`.Literal.instant(string)
            } catch {
                throw .dataCorrupted("\(string) as a timestamp")
            }
        }
    }

    mutating func decode(_ columnType: IETF.RFC.`4122`.UUID.Type) throws(SQL.Query.Decoding.Error) -> IETF.RFC.`4122`.UUID? {
        try decode(String.self).map { string throws(SQL.Query.Decoding.Error) in
            do {
                return try IETF.RFC.`4122`.UUID(string)
            } catch {
                throw .dataCorrupted("\(string) as a UUID")
            }
        }
    }
}
