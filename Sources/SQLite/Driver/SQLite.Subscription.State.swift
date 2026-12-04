internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite.Subscription {
    struct State {
        /// The answer of the last publication, to compare the next with.
        var last: Value?
        /// The tables the read took its last answer from. Empty for a read that named none, such as one of a
        /// pragma: that one is read again after every write.
        var region: SQLite.Region
        /// The latest publication that the listener has not taken yet.
        var latest: (number: Int, element: Element)?
        /// The highest publication that the listener took.
        var taken = 0
        var waiter: CheckedContinuation<Delivery?, Never>?
        /// The waiter was taken out to be resumed, and its `next` is not yet back on the listener's actor.
        var transit = false
        /// Writes that wait, each until the listener has taken a publication that is not below `need`.
        var acknowledgements: [(need: Int, continuation: CheckedContinuation<Void, Never>)] = []
        var gone = false
        /// The task that iterates: the one that called `next` last.
        var task: UInt = 0
    }
}
