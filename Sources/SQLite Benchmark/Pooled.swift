#if SQL
    actor Pooled {
        var count = 0
    }

    extension Pooled {
        func work(_ rounds: Int) -> Int {
            count = stride(from: 0, to: rounds, by: 1).reduce(count) { ($0 &* 31) &+ $1 }
            count &+= 1
            return count
        }
    }
#endif
