#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import Foundation
    import Synchronization

    final class Ticker: Sendable {
        private let seconds: Atomic<Int64>

        init(secondsSinceUnixEpoch: Int64 = 0) {
            seconds = Atomic(secondsSinceUnixEpoch)
        }

        var secondsSinceUnixEpoch: Int64 {
            seconds.load(ordering: .sequentiallyConsistent)
        }

        var nanoseconds: Int64 {
            secondsSinceUnixEpoch * 1_000_000_000
        }

        func callAsFunction() -> Date {
            Date(timeIntervalSince1970: TimeInterval(secondsSinceUnixEpoch))
        }

        func advance(by seconds: Int64) {
            self.seconds.add(seconds, ordering: .sequentiallyConsistent)
        }
    }
#endif
