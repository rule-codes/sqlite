import Byte
public import ISO_9075_Foundation
import SQL

extension SQLite {
    public struct Affinity: RawRepresentable, Sendable {
        public let rawValue: ISO.`9075`.Fragment

        public init(rawValue: ISO.`9075`.Fragment) {
            self.rawValue = rawValue
        }
    }
}

extension SQLite.Affinity {
    public static let blob = Self(rawValue: "BLOB")
    public static let integer = Self(rawValue: "INTEGER")
    public static let numeric = Self(rawValue: "NUMERIC")
    public static let real = Self(rawValue: "REAL")
    public static let text = Self(rawValue: "TEXT")
}

extension SQLite {
    @available(*, deprecated, renamed: "Affinity")
    public typealias TypeAffinity = Affinity
}
