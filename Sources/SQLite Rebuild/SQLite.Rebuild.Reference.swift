#if SQL
    internal import SQLite_Handle_Error

    extension SQLite.Rebuild {
        struct Reference: Hashable {
            let table: String

            let row: Int64?

            let parent: String

            let key: Int64?
        }
    }
#endif
