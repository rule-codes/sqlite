#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite {
        protocol Follower: AnyObject, Sendable {
            func refresh(on core: SQLite.Connection.Core, number: Int) -> (any Settlement)?
            func reads(_ written: SQLite.Region) -> Bool
            func isListener(_ task: UInt?) -> Bool
            var isGone: Bool { get }
        }
    }
#endif
