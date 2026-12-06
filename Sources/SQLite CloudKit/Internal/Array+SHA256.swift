#if CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        import CryptoKit

        extension [Byte] {
            var sha256: Data {
                Data(SHA256.hash(data: Data(self)))
            }
        }
    #endif
#endif
