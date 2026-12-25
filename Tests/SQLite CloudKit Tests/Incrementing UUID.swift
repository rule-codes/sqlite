#if SQL && CloudKit && canImport(CloudKit)
    import CloudKit
    import IETF_RFC_9562
    import Synchronization

    final class Incrementing: Sendable {
        private let count = Atomic<UInt64>(0)

        func callAsFunction() -> IETF.RFC.`9562`.UUID {
            IETF.RFC.`9562`.UUID(
                count.add(1, ordering: .sequentiallyConsistent).oldValue
            )
        }
    }

    extension IETF.RFC.`9562`.UUID {
        init(_ value: UInt64) {
            self.init(
                bytes: (
                    0, 0, 0, 0, 0, 0, 0, 0,
                    UInt8(truncatingIfNeeded: value >> 56),
                    UInt8(truncatingIfNeeded: value >> 48),
                    UInt8(truncatingIfNeeded: value >> 40),
                    UInt8(truncatingIfNeeded: value >> 32),
                    UInt8(truncatingIfNeeded: value >> 24),
                    UInt8(truncatingIfNeeded: value >> 16),
                    UInt8(truncatingIfNeeded: value >> 8),
                    UInt8(truncatingIfNeeded: value)
                )
            )
        }
    }
#endif
