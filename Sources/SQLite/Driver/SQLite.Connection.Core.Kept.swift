#if SQL
    internal import SQLite_Handle
    internal import SQLite_Handle_Error
    internal import SQLite_SQL

    extension SQLite.Connection.Core {
        @safe
        final class Kept {
            var statement: SQLite.Statement
            @unsafe let pointer: OpaquePointer
            var footprint: SQLite.Footprint

            init(_ statement: consuming SQLite.Statement, footprint: SQLite.Footprint) {
                unsafe self.pointer = statement.pointer
                self.statement = statement
                self.footprint = footprint
            }
        }
    }
#endif
