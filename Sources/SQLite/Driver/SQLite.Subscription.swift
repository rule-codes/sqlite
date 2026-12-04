internal import ISO_9075_Call_Level_Interface
internal import SQLite_SQL
internal import Synchronization

extension SQLite {
    /// One listener of one followed read: the latest answer it has not taken, and the writes that wait for it.
    final class Subscription<Value: Sendable>: Follower {
        /// The listener's actor, known from `observe` on.
        let isolation: any Actor
        let body: @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.Error) -> Value
        /// Whether two answers are the same, for a read whose equal answers yield nothing.
        let same: (@Sendable (Value, Value) -> Bool)?
        /// Whether the tables are the ones the body read last. False for a listener that named its tables itself.
        let measures: Bool
        private let state: Mutex<State>

        /// `first` is the answer at registration. With `yieldsFirst` it is the sequence's first element; without, the
        /// one that registers has it already, and the sequence starts at the next answer.
        init(
            isolation: some Actor,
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
    }
}

extension SQLite.Subscription {
    typealias Element = Result<Value, ISO.`9075`.Error>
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
    func settle(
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
