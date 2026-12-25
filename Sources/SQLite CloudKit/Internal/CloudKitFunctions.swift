#if SQL && CloudKit
    #if canImport(CloudKit)
        import SQLite
        import SQLite_SQL
        import CloudKit
        import Foundation
        import SQL

        @DatabaseFunction(
            "rulecodes_icloud_hasPermission",
            as: ((SQLite.Sync.Archive.System<CKShare>?) -> Bool).self,
            isDeterministic: true
        )
        func hasPermission(_ share: CKShare?) -> Bool {
            guard let share else { return true }
            return share.publicPermission == .readWrite
                || share.currentUserParticipant?.permission == .readWrite
        }
    #endif

#endif
