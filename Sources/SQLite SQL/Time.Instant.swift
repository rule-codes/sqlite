#if SQL
    import Time

    extension Time.Instant {
        init(secondsSinceUnixEpoch seconds: Double) {
            let whole = seconds.rounded(.down)
            self.init(
                _unchecked: (),
                secondsSinceUnixEpoch: Int64(whole),
                nanosecondFraction: Int32(((seconds - whole) * 1_000_000_000).rounded(.down))
            )
        }
    }
#endif
