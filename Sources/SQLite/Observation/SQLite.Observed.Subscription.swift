#if SQL && Observation
    public import SQLite_SQL
    internal import ISO_9075_3
    import Synchronization

    extension SQLite.Observed {
        // UNFROZEN: its cancellation state is an implementation detail and can change.
        public struct Subscription: Sendable {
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
            get async throws(ISO.`9075`.`3`.Error) {
                let onCancel = onCancel
                let task = Task {
                    let (never, waiting) = AsyncStream<Never>.makeStream()
                    await withTaskCancellationHandler {
                        var iterator = never.makeAsyncIterator()
                        _ = await iterator.next()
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
                throw ISO.`9075`.`3`.Error(SQLite.Error.cancelled)
            }
        }

        public func cancel() {
            cancellable.task.withLock { $0 }?.cancel()
        }
    }
#endif
