#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization

    extension SQLite {
        final class Subscription<Value: Sendable>: Follower {
            let isolation: any Actor
            let body: @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
            let same: (@Sendable (Value, Value) -> Bool)?
            let measures: Bool
            // SAFETY: refreshed from SQLite's synchronous commit hook on the writer's connection and read by its async iterator; no await inside.
            private let state: Mutex<State>

            init(
                isolation: some Actor,
                first: Value?,
                region: SQLite.Region,
                yieldsFirst: Bool = true,
                pulled: Bool = false,
                measures: Bool = true,
                same: (@Sendable (Value, Value) -> Bool)?,
                body: @escaping @Sendable (borrowing SQLite.Connection) throws(ISO.`9075`.`3`.Error) -> Value
            ) {
                self.isolation = isolation
                self.body = body
                self.same = same
                self.measures = measures
                var state = State(region: region)
                state.pulled = pulled
                state.last = first
                if yieldsFirst, let first { state.latest = (0, .success(first)) }
                self.state = Mutex(state)
            }
        }
    }

    extension SQLite.Subscription {
        typealias Element = Result<Value, ISO.`9075`.`3`.Error>
    }

    extension SQLite.Subscription {
        var isGone: Bool { state.withLock { $0.gone } }

        func isListener(_ task: UInt?) -> Bool {
            task != nil && state.withLock { $0.task == task && !$0.gone }
        }

        func reads(_ written: SQLite.Region) -> Bool {
            state.withLock { $0.region.isEmpty || $0.region.intersects(written) }
        }

        func refresh(on core: SQLite.Connection.Core, number: Int) -> (any SQLite.Settlement)? {
            let (element, region): (Element, SQLite.Region) = core.measure {
                do throws(ISO.`9075`.`3`.Error) {
                    return .success(try body(SQLite.Connection(core)))
                } catch {
                    return .failure(error)
                }
            }
            let published: Published? = state.withLock { state in
                if state.gone { return nil }
                state.refreshed = true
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

        func seed(_ first: Value, region: SQLite.Region) {
            state.withLock { state in
                guard !state.refreshed else { return }
                state.last = first
                state.region = region
            }
        }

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
                        if !state.pulled || state.taken >= number { return false }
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
                        state.pulled = true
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
                    Self.resume(released)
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
            Self.resume(released)
            if case .failure? = delivery?.element { leave() }
            return delivery?.element
        }

        private static func release(_ state: inout State) -> [CheckedContinuation<Void, Never>] {
            let done = state.acknowledgements.filter { $0.need <= state.taken }.map(\.continuation)
            state.acknowledgements.removeAll { $0.need <= state.taken }
            return done
        }

        private static func resume(_ acknowledgements: [CheckedContinuation<Void, Never>]) {
            for acknowledgement in acknowledgements { acknowledgement.resume() }
        }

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
            Self.resume(waiting)
        }
    }
#endif
