internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite.Subscription {
    enum Published: Sendable {
        case waiter(CheckedContinuation<Delivery?, Never>)
        case kept
    }
}
