#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit

        package struct ShareMetadata: Hashable {
            package var containerIdentifier: String
            package var hierarchicalRootRecordID: CKRecord.ID?
            package var rootRecord: CKRecord?
            package var share: CKShare
            package var cloudKit: CKShare.Metadata?
            package init(_ metadata: CKShare.Metadata) {
                self.containerIdentifier = metadata.containerIdentifier
                self.hierarchicalRootRecordID = metadata.hierarchicalRootRecordID
                self.rootRecord = metadata.rootRecord
                self.share = metadata.share
                self.cloudKit = metadata
            }
            package init(
                containerIdentifier: String,
                hierarchicalRootRecordID: CKRecord.ID?,
                rootRecord: CKRecord?,
                share: CKShare
            ) {
                self.containerIdentifier = containerIdentifier
                self.hierarchicalRootRecordID = hierarchicalRootRecordID
                self.rootRecord = rootRecord
                self.share = share
                self.cloudKit = nil
            }
        }
    #endif
#endif
