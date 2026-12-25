#if SQL && CloudKit
    #if DEBUG && canImport(CloudKit)
        import CloudKit
        import TabularData
        import os
        import SQLite_SQL

        extension CKDatabase.Scope {
            var label: String {
                switch self {
                case .public: "global"
                case .private: "private"
                case .shared: "shared"
                @unknown default: "unknown"
                }
            }
        }
    #endif
#endif
