#if SQL
    actor Pooled {
        var count = 0
    }

    extension Pooled {
        func work(_ rounds: Int) -> Int {
            count = (0..<rounds).reduce(count) { ($0 &* 31) &+ $1 }
            count &+= 1
            return count
        }
    }
#endif
