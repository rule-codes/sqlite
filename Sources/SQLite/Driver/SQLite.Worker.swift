#if SQL
    internal import ISO_9075_3
    internal import SQLite_SQL
    internal import Synchronization
    internal import Thread

    extension SQLite {
        actor Worker {
            nonisolated let executor: Thread.Executor
            nonisolated let slot: SQLite.Connection.Slot

            private let checkpointer: Worker?

            private var copying: Task<Void, Never>?

            private var copied = 0

            init(slot: SQLite.Connection.Slot, checkpointer: Worker? = nil) {
                self.executor = Thread.Executor()
                self.slot = slot
                self.checkpointer = checkpointer
            }
        }
    }

    extension SQLite.Worker {
        @usableFromInline
        nonisolated var unownedExecutor: UnownedSerialExecutor {
            unsafe executor.asUnownedSerialExecutor()
        }

        func run<Value, Thrown: Swift.Error>(
            _ scope: SQLite.Connection.Slot.Scope,
            publishing receipt: SQLite.Hub.Receipt? = nil,
            _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
        ) throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
            defer {
                if let checkpointer, let threshold = slot.threshold, copying == nil {
                    let logged = slot.logged.load(ordering: .relaxed)
                    let logRestarted = logged < copied
                    if logRestarted { copied = 0 }
                    if logged - copied >= threshold {
                        copied = logged
                        copying = Task {
                            await checkpointer.checkpoint()
                            self.copying = nil
                        }
                    }
                }
            }
            return try slot.run(scope, publishing: receipt, body)
        }

        private func checkpoint() {
            slot.checkpoint()
        }

        func settled() async {
            while let copying { await copying.value }
        }

        func restore(from source: SQLite.Connection.Slot) throws(SQLite.Error) {
            try slot.restore(from: source)
        }
    }
#endif
