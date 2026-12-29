#if SQL
    struct Stamps: Sendable {
        var out = 0.0
        var body = 0.0
        var back = 0.0
    }

    extension Stamps {
        mutating func add(_ before: ContinuousClock.Instant, _ inside: (ContinuousClock.Instant, ContinuousClock.Instant)) {
            let after = clock.now
            out += (inside.0 - before).nanoseconds
            body += (inside.1 - inside.0).nanoseconds
            back += (after - inside.1).nanoseconds
        }

        var whole: Double { out + body + back }
    }

    extension Duration {
        var nanoseconds: Double { Double(attoseconds) / 1e9 }
    }
#endif
