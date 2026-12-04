import Thread_Actor
import Thread_Executor

/// An actor on a thread of its own, as the driver's connections are, that counts.
actor Idle {
    nonisolated let executor = Kernel.Thread.Executor()
    var count = 0
}

extension Idle {
    nonisolated var unownedExecutor: UnownedSerialExecutor { unsafe executor.asUnownedSerialExecutor() }

    func work(_ rounds: Int) -> Int {
        count = (0..<rounds).reduce(count) { ($0 &* 31) &+ $1 }
        count &+= 1
        return count
    }
}
