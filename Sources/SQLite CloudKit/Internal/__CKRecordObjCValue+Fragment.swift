#if CloudKit
    #if canImport(CloudKit)
        import Byte
        import CloudKit
        public import SQL
        import Time

        extension __CKRecordObjCValue {
            var queryFragment: ISO.`9075`.Fragment {
                switch self {
                case let value as Int64: value.queryFragment
                case let value as Double: value.queryFragment
                case let value as String: value.queryFragment
                case let value as Data: [Byte](value).queryFragment
                case let value as Date: Time.Instant(value).queryFragment

                default:
                    "\(ISO.`9075`.Value.invalid(ISO.`9075`.Value.Failure("\(type(of: self)) is not bindable")))"
                }
            }
        }
    #endif
#endif
