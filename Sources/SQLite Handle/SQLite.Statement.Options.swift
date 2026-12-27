internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Statement {
    @frozen public struct Options: OptionSet, Hashable, Sendable {
        public let rawValue: UInt32

        public init(rawValue: UInt32) {
            self.rawValue = rawValue
        }
    }
}

extension SQLite.Statement.Options {
    public static var persistent: Self { Self(rawValue: UInt32(bitPattern: SQLITE_PREPARE_PERSISTENT)) }
}

extension SQLite.Statement.Options {
    var bits: UInt32 { rawValue }
}
