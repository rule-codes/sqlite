internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite.Subscription {
    /// An answer and the number of its publication.
    struct Delivery: Sendable {
        let number: Int
        let element: Element
    }
}
