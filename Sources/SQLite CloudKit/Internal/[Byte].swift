#if SQL && CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        import CryptoKit

        extension [Byte] {
            init(_ data: Data) {
                self = unsafe data.withUnsafeBytes { unsafe [Byte](bitPatterns: $0) }
            }

            var sha256: Data {
                Data(SHA256.hash(data: Data(self)))
            }
        }
    #endif
#endif
