package import ISO_9075_Call_Level_Interface
package import SQLite_SQL

extension SQLite.Error {
    package init(_ error: ISO.`9075`.Error) {
        switch error {
        case .decoding, .binding: self.init(extendedCode: .mismatch, message: "\(error)")
        case .connection, .execution, .transaction: self.init(extendedCode: .error, message: "\(error)")

        case .diagnostic(let diagnostic):
            self.init(extendedCode: Code(diagnostic) ?? .error, message: diagnostic.message)
        }
    }
}
