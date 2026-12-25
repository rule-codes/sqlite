#if SQL && CloudKit
    #if canImport(CloudKit)
        package import CloudKit
        package import SQLite_SQL
        import SQLite

        extension SQLite.Sync.Engine {
            package struct State {
                package var engines = SQLite.Sync.Engine.Pair()
                package var observer: (@Sendable () -> Void)?
                var sending = 0
                var fetching = 0
                var start: Task<Void, Never>?
                var sent: [CKRecord.ID: Int64] = [:]
                package var resends: [CKDatabase.Scope: Resend] = [:]
                var collected: Set<CKRecord.ID> = []
                var refused: [CKDatabase.Scope: Set<CKRecord.ID>] = [:]
                var boundary: SQLite.Boundary?
                var lastError: SQLite.Sync.Engine.Error?
                #if DEBUG && canImport(DeveloperToolsSupport)
                    var previewTimer: Task<Void, Never>?
                #endif
            }
        }

        extension SQLite.Sync.Engine.State {
            package var running: SQLite.Sync.Engine.Pair? {
                engines.isRunning ? engines : nil
            }

            mutating func takeTasks() -> [Task<Void, Never>] {
                var tasks = [start].compactMap(\.self)
                start = nil
                tasks += resends.values.compactMap(\.task)
                resends = [:]
                #if DEBUG && canImport(DeveloperToolsSupport)
                    if let previewTimer { tasks.append(previewTimer) }
                    previewTimer = nil
                #endif
                return tasks
            }
        }
    #endif
#endif
