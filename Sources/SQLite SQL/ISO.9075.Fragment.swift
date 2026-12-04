package import ISO_9075_Foundation

extension ISO.`9075`.Fragment {
    package func compiled(statementType: String) -> Self {
        do throws(ISO.`9075`.Value.Failure) {
            return Self(try SQLite().inline(self))
        } catch {
            preconditionFailure("A '\(statementType)' statement cannot inline \(error.description)")
        }
    }
}
