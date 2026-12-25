#if SQL
    public import ISO_9075_2
    public import SQL
    public import Time

    public protocol _SQLiteDateRepresentation: SQL.Query.Representable where QueryOutput == Time.Instant {
        static var _timeValueModifiers: [ISO.`9075`.`2`.Fragment] { get }
        static func _dateStorage(_ arguments: [ISO.`9075`.`2`.Fragment]) -> ISO.`9075`.`2`.Fragment
    }

    extension Time.Instant: _SQLiteDateRepresentation {
        public static var _timeValueModifiers: [ISO.`9075`.`2`.Fragment] { [] }
        public static func _dateStorage(_ arguments: [ISO.`9075`.`2`.Fragment]) -> ISO.`9075`.`2`.Fragment {
            subsecDateTime(arguments)
        }
    }

    func subsecDateTime(_ arguments: [ISO.`9075`.`2`.Fragment] = []) -> ISO.`9075`.`2`.Fragment {
        return "datetime(\((arguments + ["'subsec'"]).joined(separator: ", ")))"
    }

    extension SQLite.Instant.Unix: _SQLiteDateRepresentation {
        public static var _timeValueModifiers: [ISO.`9075`.`2`.Fragment] { ["'unixepoch'"] }
        public static func _dateStorage(_ arguments: [ISO.`9075`.`2`.Fragment]) -> ISO.`9075`.`2`.Fragment {
            "unixepoch(\(arguments.joined(separator: ", ")))"
        }
    }

    extension SQLite.Instant.Julian: _SQLiteDateRepresentation {
        public static var _timeValueModifiers: [ISO.`9075`.`2`.Fragment] { [] }
        public static func _dateStorage(_ arguments: [ISO.`9075`.`2`.Fragment]) -> ISO.`9075`.`2`.Fragment {
            "julianday(\(arguments.joined(separator: ", ")))"
        }
    }
#endif
