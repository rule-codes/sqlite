#if SQL
    public import SQL

    extension SQLite.Affinity {
        public protocol `Protocol`: SQL.Query.Bindable {
            static var affinity: SQLite.Affinity { get }
        }
    }
#endif
