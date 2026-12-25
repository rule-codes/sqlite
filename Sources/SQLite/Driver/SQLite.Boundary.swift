#if SQL
    internal import ISO_9075_3
    package import SQLite_SQL

    extension SQLite {
        package final class Boundary: Sendable {
            let commit: @Sendable (borrowing SQLite.Connection) -> Void

            let rollback: @Sendable () -> Void

            package init(
                commit: @escaping @Sendable (borrowing SQLite.Connection) -> Void,
                rollback: @escaping @Sendable () -> Void
            ) {
                self.commit = commit
                self.rollback = rollback
            }
        }
    }

    extension SQLite.Database {
        package func watch(_ boundary: SQLite.Boundary) {
            hub.add(boundary)
        }

        package func unwatch(_ boundary: SQLite.Boundary) {
            hub.remove(boundary)
        }
    }
#endif
