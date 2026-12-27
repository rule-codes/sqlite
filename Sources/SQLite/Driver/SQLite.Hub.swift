#if SQL
    internal import ISO_9075_3
    public import SQLite_SQL
    internal import Synchronization

    extension SQLite {
        @usableFromInline
        final class Hub: Sendable {
            // SAFETY: followers are published to from SQLite's synchronous commit hook on the writer's connection; no await inside.
            private let state = Mutex(State())

            private let watched = Atomic<Bool>(false)

            deinit {
                for watcher in state.withLock({ $0.watchers }) { watcher.continuation.finish() }
            }
        }
    }

    extension SQLite.Hub {
        func add(_ follower: some SQLite.Follower) {
            state.withLock { $0.followers.append(follower) }
        }

        func remove(_ follower: some SQLite.Follower) {
            state.withLock { state in state.followers.removeAll { $0 === follower } }
        }

        func add(_ boundary: SQLite.Boundary) {
            state.withLock { $0.boundaries.append(boundary) }
        }

        func remove(_ boundary: SQLite.Boundary) {
            state.withLock { state in state.boundaries.removeAll { $0 === boundary } }
        }

        var isWatched: Bool { watched.load(ordering: .acquiring) }

        var followed: Set<String> {
            state.withLock { state in Set(state.watchers.lazy.flatMap(\.tables).map(\.folded)) }
        }

        func add(_ watcher: SQLite.Commit.Watcher) {
            state.withLock { state in
                state.watchers.append(watcher)
                watched.store(true, ordering: .releasing)
            }
        }

        func remove(_ watcher: SQLite.Commit.Watcher) {
            state.withLock { state in
                state.watchers.removeAll { $0 === watcher }
                watched.store(!state.watchers.isEmpty, ordering: .releasing)
            }
        }

        func give(_ tally: SQLite.Commit.Tally, followed: Set<String>, written: SQLite.Region) {
            for watcher in state.withLock({ $0.watchers }) { watcher.give(tally, followed: followed, written: written) }
        }

        func committed(on core: SQLite.Connection.Core) {
            let boundaries = state.withLock { $0.boundaries }
            guard !boundaries.isEmpty else { return }
            let (guarded, publishing) = (core.guarded, core.publishing)
            core.guarded = true
            core.publishing = true
            defer {
                core.guarded = guarded
                core.publishing = publishing
            }
            for boundary in boundaries { boundary.commit(SQLite.Connection(core)) }
        }

        func rolledBack() {
            for boundary in state.withLock({ $0.boundaries }) { boundary.rollback() }
        }

        func publish(on core: SQLite.Connection.Core, into receipt: Receipt) {
            let written = core.footprint.writes
            guard !written.isEmpty else { return }
            let (number, followers): (Int, [any SQLite.Follower]) = state.withLock { state in
                state.followers.removeAll { $0.isGone }
                let stale = state.followers.filter { $0.reads(written) }
                guard !stale.isEmpty else { return (0, []) }
                state.number += 1
                return (state.number, stale)
            }
            guard !followers.isEmpty else { return }
            core.guarded = true
            core.publishing = true
            for follower in followers {
                if let settlement = follower.refresh(on: core, number: number) { receipt.add(settlement) }
            }
            core.publishing = false
            core.guarded = false
        }

        nonisolated(nonsending) func settle(_ receipt: Receipt) async {
            let settlements = receipt.take()
            guard !settlements.isEmpty else { return }
            let task = SQLite.Hub.currentTask()
            let fromListener = state.withLock { state in state.followers.contains { $0.isListener(task) } }
            if fromListener {
                for settlement in settlements { settlement.deliver() }
            } else {
                var lines: [[any SQLite.Settlement]] = []
                lines.reserveCapacity(settlements.count)
                var actors: [ObjectIdentifier: Int] = [:]
                for settlement in settlements {
                    guard settlement.isAwaited else {
                        lines.append([settlement])
                        continue
                    }
                    let actor = ObjectIdentifier(settlement.isolation)
                    if let index = actors[actor] {
                        lines[index].append(settlement)
                    } else {
                        actors[actor] = lines.count
                        lines.append([settlement])
                    }
                }
                if let line = lines.first, lines.count == 1 {
                    for settlement in line { await settlement.settle() }
                } else {
                    await withTaskGroup(of: Void.self) { group in
                        for line in lines {
                            group.addImmediateTask { for settlement in line { await settlement.settle() } }
                        }
                    }
                }
            }
        }

        static func currentTask() -> UInt? {
            unsafe withUnsafeCurrentTask { task in unsafe task.map { unsafe unsafeBitCast($0, to: UInt.self) } }
        }
    }
#endif
