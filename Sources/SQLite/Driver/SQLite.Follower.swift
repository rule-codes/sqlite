internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite {
    /// One followed read, with its value type erased.
    protocol Follower: AnyObject, Sendable {
        /// Reads again on the writer's connection and publishes the answer if it changed. Synchronous, and called in
        /// commit order.
        func refresh(on core: SQLite.Connection.Core, number: Int) -> (any Settlement)?
        /// Whether a write to `written` can have changed this follower's answer.
        func reads(_ written: SQLite.Region) -> Bool
        /// Whether `task` is the task of this follower's loop.
        func isListener(_ task: UInt) -> Bool
        var isGone: Bool { get }
    }
}
