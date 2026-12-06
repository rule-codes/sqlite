#if CloudKit
    #if canImport(CloudKit)
        import Foundation
        import Time

        extension Time.Instant {
            init(_ date: Date) {
                let seconds = date.timeIntervalSince1970.rounded(.down)
                self.init(
                    _unchecked: (),
                    secondsSinceUnixEpoch: Int64(seconds),
                    nanosecondFraction: min(
                        Int32(((date.timeIntervalSince1970 - seconds) * 1_000_000_000).rounded()),
                        999_999_999
                    )
                )
            }
        }
    #endif
#endif
