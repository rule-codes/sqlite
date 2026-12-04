public import ISO_9075_Call_Level_Interface
public import SQLite_SQL
internal import SQLite_Shims

extension SQLite.Error {
    /// An SQLite result code (<https://www.sqlite.org/rescode.html>).
    public struct Code: RawRepresentable, Hashable, Sendable {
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
    // swift-linter:disable:next compound identifier
    // REASON: it shares the word `not` only with the deprecated forwarder `notADatabase`.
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
    /// The file is not a database (`SQLITE_NOTADB`).
    public static let unrecognized = Self(rawValue: 26)

    /// The extended result code of a ``constraint`` that `kind` failed, such as `SQLITE_CONSTRAINT_UNIQUE`.
    public static func constraint(_ kind: Constraint) -> Self {
        Self(rawValue: 19 | kind.rawValue << 8)
    }
}

extension SQLite.Error.Code {
    @available(*, deprecated, renamed: "unrecognized")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public static var notADatabase: Self { unrecognized }

    @available(*, deprecated, message: "rewrite: .constraint(.foreign)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public static var foreignKeyConstraint: Self { constraint(.foreign) }

    @available(*, deprecated, message: "rewrite: .constraint(.unique)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public static var uniqueConstraint: Self { constraint(.unique) }

    @available(*, deprecated, message: "rewrite: .constraint(.primary)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public static var primaryKeyConstraint: Self { constraint(.primary) }

    @available(*, deprecated, message: "rewrite: .constraint(.nullability)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public static var notNullConstraint: Self { constraint(.nullability) }

    @available(*, deprecated, message: "rewrite: .constraint(.check)")
    // swift-linter:disable:next compound identifier
    // REASON: a deprecated forwarder keeps its old name for one landing.
    public static var checkConstraint: Self { constraint(.check) }
}

extension SQLite.Error.Code {
    /// The extended result code SQLite reported for `diagnostic`: its native code. `nil` for a diagnostic that carries
    /// none, which SQLite did not report.
    public init?(_ diagnostic: ISO.`9075`.Diagnostic) {
        guard let code = diagnostic.native else { return nil }
        self.init(rawValue: code)
    }

    /// The extended result code SQLite reported for `error`, when it is a diagnostic SQLite reported.
    public init?(_ error: ISO.`9075`.Error) {
        guard case .diagnostic(let diagnostic) = error else { return nil }
        self.init(diagnostic)
    }

    /// The primary result code of `code`: its least significant 8 bits.
    public init(primary code: Self) {
        self.init(rawValue: code.rawValue & 0xFF)
    }
}

extension SQLite.Error.Code: CustomStringConvertible {
    /// The result code as SQLite numbers it.
    public var description: String { "\(rawValue)" }
}
