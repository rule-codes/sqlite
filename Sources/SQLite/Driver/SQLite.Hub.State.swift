internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite.Hub {
    struct State {
        /// The number of the last publication. Each commit that is published gets the next one.
        var number = 0
        var followers: [any SQLite.Follower] = []
    }
}
