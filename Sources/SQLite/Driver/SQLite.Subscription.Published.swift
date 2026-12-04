internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite.Subscription {
    /// What `publish` found, for the wait that follows it.
    enum Published: Sendable {
        /// The listener waited for an answer. This continuation is its `next`.
        case waiter(CheckedContinuation<Delivery?, Never>)
        /// The listener did not wait. The answer is kept as the latest.
        case kept
    }
}
