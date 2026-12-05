public import ISO_9075_Foundation
public import SQL
public import Time

public protocol _SQLiteDateRepresentation: SQL.Query.Representable where QueryOutput == Time.Instant {
    static var _timeValueModifiers: [ISO.`9075`.Fragment] { get }
    static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment
}

extension Time.Instant: _SQLiteDateRepresentation {
    public static var _timeValueModifiers: [ISO.`9075`.Fragment] { [] }
    public static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment {
        subsecDateTime(arguments)
    }
}

func subsecDateTime(_ arguments: [ISO.`9075`.Fragment] = []) -> ISO.`9075`.Fragment {
    return "datetime(\((arguments + ["'subsec'"]).joined(separator: ", ")))"
}

extension SQLite.Instant.Unix: _SQLiteDateRepresentation {
    public static var _timeValueModifiers: [ISO.`9075`.Fragment] { ["'unixepoch'"] }
    public static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment {
        "unixepoch(\(arguments.joined(separator: ", ")))"
    }
}

extension SQLite.Instant.Julian: _SQLiteDateRepresentation {
    public static var _timeValueModifiers: [ISO.`9075`.Fragment] { [] }
    public static func _dateStorage(_ arguments: [ISO.`9075`.Fragment]) -> ISO.`9075`.Fragment {
        "julianday(\(arguments.joined(separator: ", ")))"
    }
}
