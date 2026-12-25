#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite.Hub {
        struct State {
            var number = 0
            var followers: [any SQLite.Follower] = []
            var boundaries: [SQLite.Boundary] = []
            var watchers: [SQLite.Commit.Watcher] = []
        }
    }
#endif
