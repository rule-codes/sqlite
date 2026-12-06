#if CloudKit
    #if canImport(CloudKit)
        public import CloudKit

        extension CKSyncEngine.State: CKSyncEngineStateProtocol {
        }
    #endif
#endif
