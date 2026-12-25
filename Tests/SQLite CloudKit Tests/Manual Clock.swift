#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import Synchronization

    final class Stepper: Clock, Sendable {
        struct Instant: InstantProtocol {
            let offset: Duration

            func advanced(by duration: Duration) -> Self {
                Self(offset: offset + duration)
            }

            func duration(to other: Self) -> Duration {
                other.offset - offset
            }

            static func < (lhs: Self, rhs: Self) -> Bool {
                lhs.offset < rhs.offset
            }
        }

        private struct Sleeper {
            let id: Int
            let deadline: Instant
            let continuation: CheckedContinuation<Void, any Swift.Error>
        }

        private struct State {
            var now = Instant(offset: .zero)
            var nextID = 0
            var sleepers: [Sleeper] = []
            var sleeps = 0
        }

        // SAFETY: a Mutex, not an actor: these fields change together in one step with no await inside; no atomic holds them.
        private let state = Mutex(State())

        var now: Instant {
            state.withLock { $0.now }
        }

        var minimumResolution: Duration {
            .zero
        }

        func sleep(until deadline: Instant, tolerance: Duration? = nil) async throws {
            let id = state.withLock { state in
                defer { state.nextID += 1 }
                return state.nextID
            }
            try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    let resumption: Result<Void, any Swift.Error>? = state.withLock { state in
                        guard !Task.isCancelled else { return .failure(CancellationError()) }
                        guard deadline > state.now else { return .success(()) }
                        state.sleepers.append(Sleeper(id: id, deadline: deadline, continuation: continuation))
                        state.sleeps += 1
                        return nil
                    }
                    resumption.map { continuation.resume(with: $0) }
                }
            } onCancel: {
                state.withLock { state in
                    state.sleepers.firstIndex { $0.id == id }.map { state.sleepers.remove(at: $0) }
                }?
                .continuation
                .resume(throwing: CancellationError())
            }
        }

        func asleep() async {
            for _ in 0..<500 where state.withLock({ $0.sleepers.isEmpty }) {
                do {
                    // swift-linter:disable:next task sleep
                    // REASON: The mock clock has no handle to await: it waits until the request under test sleeps.
                    try await Task.sleep(for: .milliseconds(10))
                } catch {
                    return
                }
            }
        }

        func advance(by duration: Duration) async {
            let due = state.withLock { state in
                state.now = state.now.advanced(by: duration)
                let due = state.sleepers.filter { $0.deadline <= state.now }
                state.sleepers.removeAll { $0.deadline <= state.now }
                return due
            }
            for sleeper in due { sleeper.continuation.resume() }
            for _ in 0..<20 {
                // swift-linter:disable:next task sleep
                // REASON: The mock clock has no handle to await: it yields so that released sleepers run before the test reads state.
                await Task.detached(priority: .background) { await Task.yield() }.value
            }
        }

        func cycle(by duration: Duration) async {
            let sleeps = state.withLock { $0.sleeps }
            await advance(by: duration)
            for _ in 0..<500 where state.withLock({ $0.sleeps }) == sleeps {
                do {
                    try await Task.sleep(for: .milliseconds(10))
                } catch {
                    return
                }
            }
        }
    }
#endif
