#if Observation
    public import SQLite_SQL
    internal import ISO_9075_Call_Level_Interface
    import Synchronization

    extension SQLite.Observed {
        @frozen public struct Subscription: Sendable {
            private let cancellable: Cancellable = Cancellable()
            private let onCancel: @MainActor @Sendable () -> Void

            @MainActor
            init<Value>(store: SQLite.Observed.Store<Value>) {
                onCancel = { store.cancel() }
            }
        }
    }

    extension SQLite.Observed.Subscription {
        public var task: Void {
            get async throws(ISO.`9075`.Error) {
                let onCancel = onCancel
                let task = Task {
                    let (never, waiting) = AsyncStream<Never>.makeStream()
                    await withTaskCancellationHandler {
                        for await _ in never {}
                    } onCancel: {
                        waiting.finish()
                    }
                    await onCancel()
                }
                cancellable.task.withLock { $0 = task }
                await withTaskCancellationHandler {
                    await task.value
                } onCancel: {
                    task.cancel()
                }
                throw ISO.`9075`.Error(SQLite.Error.cancelled)
            }
        }

        public func cancel() {
            cancellable.task.withLock { $0 }?.cancel()
        }
    }

    extension SQLite.Observed.Subscription {
        @usableFromInline
        internal final class Cancellable: Sendable {
            let task = Mutex<Task<Void, Never>?>(nil)

            @usableFromInline
            internal init() {}
        }
    }
#endif
