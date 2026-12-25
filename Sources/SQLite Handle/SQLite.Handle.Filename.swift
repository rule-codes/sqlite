public import SQLite_Handle_Error

extension SQLite.Handle {
    public struct Filename: RawRepresentable, Hashable, Sendable, ExpressibleByStringLiteral,
        CustomStringConvertible
    {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public init(stringLiteral value: String) {
            self.rawValue = value
        }
    }
}

extension SQLite.Handle.Filename {
    public static let memory: Self = ":memory:"

    public static let temporary: Self = ""

    public var description: String { rawValue }
}
