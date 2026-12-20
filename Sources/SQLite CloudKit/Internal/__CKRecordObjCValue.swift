#if CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        import SQL
        import Time
        import Time_Foundation_Integration

        extension __CKRecordObjCValue {
            var fragment: ISO.`9075`.Fragment {
                switch self {
                case let value as Int64: return value.fragment
                case let value as Double: return value.fragment
                case let value as String: return value.fragment
                case let value as Data: return [Byte](value).fragment

                case let value as Date:
                    do throws(Time.Instant.Error) {
                        return try Time.Instant(value).fragment
                    } catch {
                        return invalid("\(value) is outside the instants Time represents")
                    }

                default:
                    return invalid("\(type(of: self)) is not bindable")
                }
            }

            private func invalid(_ reason: String) -> ISO.`9075`.Fragment {
                "\(ISO.`9075`.Value.invalid(ISO.`9075`.Value.Failure(reason)))"
            }
        }
    #endif
#endif
