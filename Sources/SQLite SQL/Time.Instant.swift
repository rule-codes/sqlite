#if SQL
    import Time

    extension Time.Instant {
        init(secondsSinceUnixEpoch seconds: Double) throws(Time.Instant.Error) {
            let whole = seconds.rounded(.down)
            guard let second = Int64(exactly: whole) else { throw .overflow }
            let nanoseconds = min((seconds - whole) * 1_000_000_000, 999_999_999)
            try self.init(secondsSinceUnixEpoch: second, nanosecondFraction: Int32(nanoseconds))
        }
    }
#endif
