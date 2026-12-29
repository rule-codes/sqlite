#if SQL
    import Thread

    actor Idle {
        nonisolated let executor = Thread.Executor()
        var count = 0
    }

    extension Idle {
        nonisolated var unownedExecutor: UnownedSerialExecutor { unsafe executor.asUnownedSerialExecutor() }

        func work(_ rounds: Int) -> Int {
            count = stride(from: 0, to: rounds, by: 1).reduce(count) { ($0 &* 31) &+ $1 }
            count &+= 1
            return count
        }
    }
#endif
