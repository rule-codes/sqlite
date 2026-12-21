public import ISO_9075_Call_Level_Interface
public import SQLite_SQL

extension SQLite {
    @frozen public struct Row: ISO.`9075`.Row, Sendable {
        public let columns: [String]
        let values: [ISO.`9075`.Value]

        public init(_ row: borrowing SQLite.Connection.Row) {
            self.columns = row.columns
            self.values = row.values
        }
    }
}

extension SQLite.Row {
    public func value(at index: Ordinal) throws(ISO.`9075`.Error) -> ISO.`9075`.Value {
        let position: Int
        do throws(Ordinal.Error) {
            position = try Int(index)
        } catch {
            throw .decoding("no column \(index)")
        }
        guard values.indices.contains(position) else { throw .decoding("no column \(index)") }
        return values[position]
    }
}
