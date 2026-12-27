#if SQL
    import SwiftSyntax

    extension Plugin.Collation {
        enum Argument {
            case string
            case unsafeRawBufferPointer
            case utf8Span
            case byteSpan
        }
    }

    extension Plugin.Collation.Argument {
        init?(_ type: TypeSyntax) {
            switch type.trimmedDescription {
            case "String", "Swift.String":
                self = .string

            case "UnsafeRawBufferPointer", "Swift.UnsafeRawBufferPointer":
                self = .unsafeRawBufferPointer

            case "UTF8Span", "Swift.UTF8Span":
                self = .utf8Span

            case "Span<UInt8>", "Span<Swift.UInt8>", "Swift.Span<UInt8>", "Swift.Span<Swift.UInt8>":
                self = .byteSpan

            default:
                return nil
            }
        }

        var isNonEscapable: Bool {
            switch self {
            case .string, .unsafeRawBufferPointer: false
            case .utf8Span, .byteSpan: true
            }
        }

        func value(of bytes: String) -> String {
            switch self {
            case .string: "Swift.String(decoding: \(bytes), as: Swift.UTF8.self)"
            case .unsafeRawBufferPointer: bytes
            case .utf8Span: "\(bytes)Span"
            case .byteSpan: "\(bytes).assumingMemoryBound(to: Swift.UInt8.self).span"
            }
        }

        func returning(_ call: String) -> String {
            switch self {
            case .string, .unsafeRawBufferPointer, .byteSpan:
                "return unsafe \(call)"

            case .utf8Span:
                """
                do {
                let lhsSpan = try unsafe Swift.UTF8Span(validating: lhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                let rhsSpan = try unsafe Swift.UTF8Span(validating: rhs.assumingMemoryBound(to: Swift.UInt8.self).span)
                return \(call)
                } catch {
                return unsafe lhs.elementsEqual(rhs)
                ? .equal
                : lhs.lexicographicallyPrecedes(rhs) ? .less : .greater
                }
                """
            }
        }
    }
#endif
