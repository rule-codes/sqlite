internal import SQLite_Handle_Error

extension SQLite.Statement.Row {
    package struct Position {
        let column: Int32

        init(_ column: Int32) {
            self.column = column
        }
    }
}
