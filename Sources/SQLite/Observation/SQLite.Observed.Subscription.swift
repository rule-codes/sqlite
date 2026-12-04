#if Observation
    public import SQLite_SQL
    internal import ISO_9075_Call_Level_Interface
    import Synchronization

    extension SQLite.Observed {
        /// A subscription associated with `@SQLite.Observed.All`, `@SQLite.Observed.One`, and `@SQLite.Fetch`
        /// observation.
        ///
        /// This value can be useful in associating the lifetime of observing a query to the lifetime of a
        /// SwiftUI view _via_ the `task` view modifier. For example, loading a query in a view's `task`
        /// will automatically cancel the observation when drilling down into a child view, and restart
        /// observation when popping back to the view:
        ///
        /// ```swift
        /// .task {
        ///   try? await $reminders.load(Reminder.all, database: database).task
        /// }
        /// ```
        public struct Subscription: Sendable {
            private let cancellable = Cancellable()
            private let onCancel: @MainActor @Sendable () -> Void

            @MainActor
            init<Value>(store: SQLite.Observed.Store<Value>) {
                onCancel = { store.cancel() }
            }
        }
    }

    extension SQLite.Observed.Subscription {
        /// An async handle to the given fetch observation.
        ///
        /// This handle will suspend until the current task is cancelled, at which point it will terminate
        /// the observation of the associated ``SQLite/Observed/All``, ``SQLite/Observed/One``, or ``SQLite/Fetch``,
        /// and throw the diagnostic of a cancelled read, whose state is `operationCanceled`.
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

        /// Cancels the database observation of the associated ``SQLite/Observed/All``, ``SQLite/Observed/One``, or
        /// ``SQLite/Fetch``.
        public func cancel() {
            cancellable.task.withLock { $0 }?.cancel()
        }
    }

    extension SQLite.Observed.Subscription {
        /// The handle's task, shared by every copy of the subscription.
        private final class Cancellable: Sendable {
            let task = Mutex<Task<Void, Never>?>(nil)
        }
    }
#endif
