/// When each part of one call began and ended: the way out, the body, and the way back.
struct Stamps: Sendable {
    var out = Duration.zero
    var body = Duration.zero
    var back = Duration.zero
}

extension Stamps {
    mutating func add(_ before: ContinuousClock.Instant, _ inside: (ContinuousClock.Instant, ContinuousClock.Instant)) {
        let after = clock.now
        out += inside.0 - before
        body += inside.1 - inside.0
        back += after - inside.1
    }

    var whole: Duration { out + body + back }
}
