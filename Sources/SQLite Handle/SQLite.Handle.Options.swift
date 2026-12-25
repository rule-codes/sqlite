internal import SQLite_Handle_C_Library_Shims
public import SQLite_Handle_Error

extension SQLite.Handle {
    @frozen public struct Options: OptionSet, Hashable, Sendable {
        public let rawValue: Int32

        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }
    }
}

extension SQLite.Handle.Options {
    public static var readonly: Self { Self(rawValue: SQLITE_OPEN_READONLY) }
    public static var readwrite: Self { Self(rawValue: SQLITE_OPEN_READWRITE) }
    public static var create: Self { Self(rawValue: SQLITE_OPEN_CREATE) }
    public static var uri: Self { Self(rawValue: SQLITE_OPEN_URI) }
    public static var memory: Self { Self(rawValue: SQLITE_OPEN_MEMORY) }
    public static var nomutex: Self { Self(rawValue: SQLITE_OPEN_NOMUTEX) }
    public static var fullmutex: Self { Self(rawValue: SQLITE_OPEN_FULLMUTEX) }
    public static var sharedcache: Self { Self(rawValue: SQLITE_OPEN_SHAREDCACHE) }
    public static var privatecache: Self { Self(rawValue: SQLITE_OPEN_PRIVATECACHE) }
    public static var nofollow: Self { Self(rawValue: SQLITE_OPEN_NOFOLLOW) }
}

extension SQLite.Handle.Options {
    var bits: Int32 { rawValue }
}
