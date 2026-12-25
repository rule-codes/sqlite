#if SQL
    public import SQL

    extension SQLite.Pragma.Foreign.Key {
        @frozen public enum Action: String, SQL.Query.Bindable, Sendable {
            case cascade = "CASCADE"
            case restrict = "RESTRICT"
            case setDefault = "SET DEFAULT"
            case setNull = "SET NULL"
            case noAction = "NO ACTION"
        }
    }
#endif
