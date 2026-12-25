#if SQL && CloudKit
    #if canImport(CloudKit)
        public import CloudKit
        public import SQLite_SQL

        extension SQLite.Sync.Engine.Schema {
            // UNFROZEN: its reason is package, so its layout cannot be part of the ABI.
            public struct Error: LocalizedError {
                package let reason: Reason
                public let debugDescription: String
            }
        }

        extension SQLite.Sync.Engine.Schema.Error {
            public var errorDescription: String? {
                "Could not synchronize data with iCloud."
            }

            static let noCloudKitContainer = Self(
                reason: .noCloudKitContainer,
                debugDescription: """
                    No default CloudKit container found. Make sure to enable iCloud entitlements in your \
                    app's "Signing & Capabilities" and add a container identifier.
                    """
            )
        }
    #endif
#endif
