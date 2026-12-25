#if SQL
    @frozen public struct _DatabaseFunctionDeallocated: Swift.Error, CustomStringConvertible, Sendable {
        let message: String
        public init(_ message: String) {
            self.message = message
        }
    }

    extension _DatabaseFunctionDeallocated {
        public var description: String {
            message
        }
    }
#endif
