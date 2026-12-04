internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite {
    /// One publication to one listener, to be settled after the commit.
    protocol Settlement: Sendable {
        /// Waits until the listener has run its body for the publication. Runs on the listener's actor.
        nonisolated(nonsending) func settle() async
        /// Gives the publication to the listener and does not wait for it.
        func deliver()
        /// The listener's actor.
        var isolation: any Actor { get }
        /// Whether the listener waited for an answer when the commit was published. Otherwise it was busy: on its way
        /// back to its actor, or in a body that has suspended.
        var isAwaited: Bool { get }
    }
}
