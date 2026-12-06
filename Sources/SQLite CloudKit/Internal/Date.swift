#if CloudKit
    #if canImport(CloudKit)
        import Foundation
        import Time

        extension Date {
            init(_ instant: Time.Instant) {
                self.init(
                    timeIntervalSince1970: Double(instant.seconds)
                        + Double(instant.nanoseconds) / 1_000_000_000
                )
            }
        }
    #endif
#endif
