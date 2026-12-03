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

        struct State {
            /// The number of the last publication. Each commit that is published gets the next one.
            var number = 0
            var followers: [any Follower] = []
        }

        /// What one commit published, for the wait that follows it.
        final class Receipt: Sendable {
            let hub: Hub
            private let settlements = Mutex<[any Settlement]>([])

            init(hub: Hub) { self.hub = hub }

            func add(_ settlement: some Settlement) { settlements.withLock { $0.append(settlement) } }

            func take() -> [any Settlement] {
                settlements.withLock { settlements in
                    defer { settlements = [] }
                    return settlements
                }
            }
        }
    }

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

extension SQLite {
    /// One listener of one followed read: the latest answer it has not taken, and the writes that wait for it.
    final class Subscription<Value: Sendable>: Follower {
        typealias Element = Result<Value, ISO.`9075`.Error>

        /// An answer and the number of its publication.
        struct Delivery: Sendable {
            let number: Int
            let element: Element
        }

        /// The listener's actor, known from `observe` on.
        let isolation: any Actor
        let body: @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Value
        /// Whether two answers are the same, for a read whose equal answers yield nothing.
        let same: (@Sendable (Value, Value) -> Bool)?
        /// Whether the tables are the ones the body read last. False for a listener that named its tables itself.
        let measures: Bool
        private let state: Mutex<State>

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

        /// `first` is the answer at registration. With `yieldsFirst` it is the sequence's first element; without, the
        /// one that registers has it already, and the sequence starts at the next answer.
        init(
            isolation: any Actor,
            first: Value,
            region: SQLite.Region,
            yieldsFirst: Bool = true,
            measures: Bool = true,
            same: (@Sendable (Value, Value) -> Bool)?,
            body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Value
        ) {
            self.isolation = isolation
            self.body = body
            self.same = same
            self.measures = measures
            var state = State(region: region)
            state.last = first
            if yieldsFirst { state.latest = (0, .success(first)) }
            self.state = Mutex(state)
        }

        /// What `publish` found, for the wait that follows it.
        enum Published: Sendable {
            /// The listener waited for an answer. This continuation is its `next`.
            case waiter(CheckedContinuation<Delivery?, Never>)
            /// The listener did not wait. The answer is kept as the latest.
            case kept
        }

        struct Publication: SQLite.Settlement {
            let subscription: Subscription
            let published: Published
            let number: Int
            let element: Element

            var isolation: any Actor { subscription.isolation }

            var isAwaited: Bool {
                if case .waiter = published { true } else { false }
            }

            nonisolated(nonsending) func settle() async {
                await subscription.settle(published, number, element, on: subscription.isolation)
            }

            func deliver() {
                if case .waiter(let waiter) = published {
                    waiter.resume(returning: subscription.isGone ? nil : Delivery(number: number, element: element))
                }
            }
        }
    }
}

extension SQLite.Subscription {
    var isGone: Bool { state.withLock { $0.gone } }

    func isListener(_ task: UInt) -> Bool {
        task != 0 && state.withLock { $0.task == task && !$0.gone }
    }

    func reads(_ written: SQLite.Region) -> Bool {
        state.withLock { $0.region.isEmpty || $0.region.intersects(written) }
    }

    /// A read that failed may have named fewer tables than it reads: it keeps the ones it had.
    func refresh(on core: SQLite.Connection.Core, number: Int) -> (any SQLite.Settlement)? {
        let (element, region): (Element, SQLite.Region) = core.measure {
            do throws(ISO.`9075`.Error) {
                return .success(try body(SQLite.Connection(core)))
            } catch {
                return .failure(error)
            }
        }
        let published: Published? = state.withLock { state in
            if state.gone { return nil }
            if measures {
                if case .success = element { state.region = region } else { state.region.formUnion(region) }
            }
            if case .success(let value) = element {
                if let last = state.last, let same, same(last, value) { return nil }
                state.last = value
            }
            if let waiter = state.waiter {
                state.waiter = nil
                state.transit = true
                return .waiter(waiter)
            }
            state.latest = (number, element)
            return .kept
        }
        return published.map { Publication(subscription: self, published: $0, number: number, element: element) }
    }

    /// Runs on the listener's actor, and returns on it. So it returns when no job of the listener runs there.
    ///
    /// When the listener left, or was cancelled, after `refresh` took its waiter out, that waiter must still be
    /// resumed by the one that holds it: here. For a listener that waited, the handshake stores the acknowledgement
    /// before the listener is resumed. For a kept answer, the write does not wait when the listener took this answer,
    /// or a later one, in a job that is over, since this runs on its actor. Otherwise the listener is on its way back
    /// to its actor, or its body has suspended, and the write waits until it has taken this answer or a later one.
    private func settle(
        _ published: Published,
        _ number: Int,
        _ element: Element,
        on actor: isolated any Actor
    ) async {
        await withCheckedContinuation { (acknowledgement: CheckedContinuation<Void, Never>) in
            var waiter: CheckedContinuation<Delivery?, Never>?
            var answer: Delivery? = Delivery(number: number, element: element)
            let wait: Bool = state.withLock { state in
                if state.gone {
                    if case .waiter(let continuation) = published {
                        waiter = continuation
                        answer = nil
                    }
                    return false
                }
                switch published {
                case .waiter(let continuation):
                    waiter = continuation
                    state.acknowledgements.append((number, acknowledgement))
                    return true

                case .kept:
                    if state.taken >= number { return false }
                    state.acknowledgements.append((number, acknowledgement))
                    return true
                }
            }
            waiter?.resume(returning: answer)
            if !wait { acknowledgement.resume() }
        }
    }
}

extension SQLite.Subscription {
    /// The next answer for the listener on `actor`.
    ///
    /// The function that gives out the sequence takes the listener's actor and the sequence is not Sendable, so the
    /// compiler refuses a listener on another actor or on none: the check of `actor` here is the last line of defence.
    /// A cancelled listener is a listener that is gone: nothing may wait for it. One cancelled while it waits for an
    /// answer gets `nil`, and the writes that wait go on.
    ///
    /// An answer that is there already is taken with no suspension: the body for it runs in the job that runs now.
    /// Back on the listener's actor, the listener keeps that actor until its body suspends or asks for the next
    /// answer. A write that is released then must get this actor to return, so it returns after the body.
    func next(isolation actor: isolated (any Actor)?) async -> Element? {
        guard actor === isolation else {
            leave()
            return .failure(.execution("a followed read was iterated off the actor that asked for it"))
        }
        if Task.isCancelled {
            leave()
            return nil
        }
        let task = SQLite.Hub.currentTask()

        let delivery: Delivery? = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                var released: [CheckedContinuation<Void, Never>] = []
                let ready: Delivery?? = state.withLock { state in
                    state.task = task
                    if state.gone { return .some(nil) }
                    if let latest = state.latest {
                        state.latest = nil
                        state.taken = max(state.taken, latest.number)
                        released = Self.release(&state)
                        return .some(Delivery(number: latest.number, element: latest.element))
                    }
                    state.waiter = continuation
                    return nil
                }
                for acknowledgement in released { acknowledgement.resume() }
                if let ready { continuation.resume(returning: ready) }
            }
        } onCancel: {
            leave()
        }

        let released = state.withLock { state in
            state.transit = false
            if let delivery { state.taken = max(state.taken, delivery.number) }
            return Self.release(&state)
        }
        for acknowledgement in released { acknowledgement.resume() }
        if case .failure? = delivery?.element { leave() }
        return delivery?.element
    }

    private static func release(_ state: inout State) -> [CheckedContinuation<Void, Never>] {
        let done = state.acknowledgements.filter { $0.need <= state.taken }.map(\.continuation)
        state.acknowledgements.removeAll { $0.need <= state.taken }
        return done
    }

    /// The listener's sequence is gone, or its task was cancelled. Nobody may wait for this listener any more.
    func leave() {
        let (waiter, waiting) = state.withLock { state in
            state.gone = true
            defer {
                state.waiter = nil
                state.acknowledgements = []
            }
            return (state.waiter, state.acknowledgements.map(\.continuation))
        }
        waiter?.resume(returning: nil)
        for acknowledgement in waiting { acknowledgement.resume() }
    }
}
