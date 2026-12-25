#if SQL && CloudKit
    #if canImport(CloudKit)
        import CloudKit
        import SQLite_SQL

        extension SQLite.Sync.Engine.State {
            package struct Resend {
                var due = false
                var queued: Set<CKRecord.ID> = []
                package var task: Task<Void, Never>?
            }
        }

        extension SQLite.Sync.Engine.State.Resend {
            mutating func note(saved: Bool, again: Set<CKRecord.ID>) {
                if saved { queued = [] }
                if !again.isSubset(of: queued) { due = true }
                queued.formUnion(again)
            }

            mutating func consume() -> Bool {
                defer { due = false }
                return due
            }
        }
    #endif
#endif
