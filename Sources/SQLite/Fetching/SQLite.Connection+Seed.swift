public import ISO_9075_Call_Level_Interface
public import SQL
public import SQLite_SQL

extension SQLite.Connection {
    /// Inserts the rows `build` lists, in order.
    public borrowing func seed(@SQL.SeedsBuilder _ build: () -> [SQL.Seed]) throws(ISO.`9075`.Error) {
        for insert in SQL.Seeds(build) {
            try insert.execute(self)
        }
    }
}
