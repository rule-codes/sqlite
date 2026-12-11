public import ISO_9075_Call_Level_Interface
public import SQLite_SQL
internal import SQLite_Shims

extension SQLite.Error {
    @frozen public struct Code: RawRepresentable, Hashable, Sendable {
        public let rawValue: Int32

        public init(rawValue: Int32) {
            self.rawValue = rawValue
        }
    }
}

extension SQLite.Error.Code {
    public static let error = Self(rawValue: 1)
    public static let `internal` = Self(rawValue: 2)
    public static let permission = Self(rawValue: 3)
    public static let abort = Self(rawValue: 4)
    public static let busy = Self(rawValue: 5)
    public static let locked = Self(rawValue: 6)
    public static let noMemory = Self(rawValue: 7)
    public static let readonly = Self(rawValue: 8)
    public static let interrupt = Self(rawValue: 9)
    public static let input = Self(rawValue: 10)
    public static let corrupt = Self(rawValue: 11)
    public static let notFound = Self(rawValue: 12)
    public static let full = Self(rawValue: 13)
    public static let cannotOpen = Self(rawValue: 14)
    public static let `protocol` = Self(rawValue: 15)
    public static let schema = Self(rawValue: 17)
    public static let tooBig = Self(rawValue: 18)
    public static let constraint = Self(rawValue: 19)
    public static let mismatch = Self(rawValue: 20)
    public static let misuse = Self(rawValue: 21)
    public static let authorization = Self(rawValue: 23)
    public static let range = Self(rawValue: 25)
    public static let unrecognized = Self(rawValue: 26)

    public static func constraint(_ kind: Constraint) -> Self {
        Self(rawValue: 19 | kind.rawValue << 8)
    }
}

extension SQLite.Error.Code {
    public init?(_ diagnostic: ISO.`9075`.Diagnostic) {
        guard let code = diagnostic.native else { return nil }
        self.init(rawValue: code)
    }

    public init?(_ error: ISO.`9075`.Error) {
        guard case .diagnostic(let diagnostic) = error else { return nil }
        self.init(diagnostic)
    }

    public init(primary code: Self) {
        self.init(rawValue: code.rawValue & 0xFF)
    }
}

extension SQLite.Error.Code: CustomStringConvertible {
    public var description: String { "\(rawValue)" }
}
