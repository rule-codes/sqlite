#if SQL
    package import ISO_9075_3
    package import SQLite_SQL

    extension SQLite.Error {
        package init(_ error: ISO.`9075`.`3`.Error) {
            switch error {
            case .decoding, .binding: self.init(extendedCode: .mismatch, message: "\(error)")
            case .connection, .execution, .transaction: self.init(extendedCode: .error, message: "\(error)")

            case .diagnostic(let diagnostic):
                self.init(extendedCode: Code(diagnostic) ?? .error, message: diagnostic.message)
            }
        }
    }

    extension SQLite.Error {
        static var closed: SQLite.Error { SQLite.Error(extendedCode: .misuse, message: "Connection is closed") }

        static var cancelled: SQLite.Error { SQLite.Error(extendedCode: .interrupt, message: "cancelled") }
    }
#endif
