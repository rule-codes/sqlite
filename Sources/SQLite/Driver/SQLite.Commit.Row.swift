#if SQL
    public import SQLite_SQL

    extension SQLite.Commit {
        @frozen public enum Row: Sendable, Hashable {
            case inserted

            case updated

            case deleted
        }
    }

    extension SQLite.Commit.Row {
        func followed(by later: Self) -> Self? {
            switch (self, later) {
            case (.inserted, .deleted): nil
            case (_, .deleted): .deleted
            case (.inserted, _): .inserted
            case (.updated, _), (.deleted, _): .updated
            }
        }
    }
#endif
