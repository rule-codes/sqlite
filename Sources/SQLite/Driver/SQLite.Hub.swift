internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite {
    /// The followed reads of one database. After each commit the writer reads every followed read again, on its own
    /// connection and so in commit order, and publishes the answers that changed. The write then waits until each
    /// listener has run its loop body for the answer, by a handshake on the listener's actor
    /// (rule-codes/sqlite#25).
    final class Hub: Sendable {
        private let state = Mutex(State())
    }
}

extension SQLite.Hub {
    var isEmpty: Bool { state.withLock { $0.followers.isEmpty } }

    func add(_ follower: some SQLite.Follower) {
        state.withLock { $0.followers.append(follower) }
    }

    func remove(_ follower: some SQLite.Follower) {
        state.withLock { state in state.followers.removeAll { $0 === follower } }
    }

    /// Called by the writer, with its connection, after a commit.
    ///
    /// A scope whose statements could write nothing left every answer as it was. A follower that reads none of the
    /// tables that were written keeps its answer and is not read. A followed read only reads: the writer's connection
    /// refuses a write for as long as they run.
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
        for follower in followers {
            if let settlement = follower.refresh(on: core, number: number) { receipt.add(settlement) }
        }
        core.guarded = false
    }

    /// Called by `write` after its commit, on the caller's isolation.
    ///
    /// A write from anywhere but a listener's loop body returns when every listener has run its body for the answer
    /// the commit left, up to the body's first suspension. A write from inside a listener's loop body delivers to
    /// every listener and does not wait: two listeners that write in reaction to each other would wait for each other.
    ///
    /// Listeners that waited for an answer are served one after another on each actor, in the order they registered,
    /// and the actors together: each body runs up to its first suspension before the next listener on its actor gets
    /// the answer. A listener that was busy is waited for beside them, so that it holds back the write and no
    /// listener. So the settlements form one line per actor, in registration order, and one line for each busy
    /// listener. Each line starts at once, so that a line on the caller's actor makes no detour over the global
    /// executor.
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
            if lines.count == 1 {
                for settlement in lines[0] { await settlement.settle() }
            } else {
                await withTaskGroup(of: Void.self) { group in
                    for line in lines {
                        group.addImmediateTask { for settlement in line { await settlement.settle() } }
                    }
                }
            }
        }
    }

    /// The identity of the current task, to know a write that a listener's loop body makes. An address: it is an
    /// identity only while that task lives, and a listener's task lives while its loop runs. A body that writes from
    /// a child task is another task, and is not seen as the listener.
    static func currentTask() -> UInt {
        unsafe withUnsafeCurrentTask { task in unsafe task.map { unsafe unsafeBitCast($0, to: UInt.self) } ?? 0 }
    }
}
