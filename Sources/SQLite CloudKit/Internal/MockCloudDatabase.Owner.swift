#if CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        extension MockCloudDatabase {
            /// The database's container, held weakly because the container owns the database.
            struct Owner {
                weak var container: MockCloudContainer?
            }
        }
    #endif
#endif
