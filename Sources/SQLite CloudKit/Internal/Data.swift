#if SQL && CloudKit
    #if canImport(CloudKit)
        import Byte
        import Foundation

        extension Data {
            init(_ bytes: [Byte]) {
                self = bytes.withUnsafeBytes { unsafe Data($0) }
            }
        }
    #endif
#endif
