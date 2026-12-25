#if SQL
    import ISO_9075_2
    public import SQL

    extension SQLite {
        @frozen public enum Conflict: Sendable {
            case abort

            case fail

            case ignore

            case replace

            case rollback
        }
    }

    extension SQLite.Conflict {
        var clause: ISO.`9075`.`2`.Fragment {
            switch self {
            case .abort: "OR ABORT"
            case .fail: "OR FAIL"
            case .ignore: "OR IGNORE"
            case .replace: "OR REPLACE"
            case .rollback: "OR ROLLBACK"
            }
        }
    }

    extension SQL.Insert {
        public func or(_ conflict: SQLite.Conflict) -> Self {
            _modifying(conflict.clause)
        }
    }

    extension SQL.Update {
        public func or(_ conflict: SQLite.Conflict) -> Self {
            _modifying(conflict.clause)
        }
    }
#endif
