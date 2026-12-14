#if CloudKit
    #if canImport(CloudKit)
        package import SQLite_SQL

        extension SQLite.Sync.Engine {
            package struct State {
                package var engines = SQLite.Sync.Engine.Pair()
                package var observer: (@Sendable () -> Void)?
                var sending = 0
                var fetching = 0
                var start: Task<Void, Never>?
                var stoppedSave: Task<Void, Never>?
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
                var tasks = [start, stoppedSave].compactMap(\.self)
                start = nil
                stoppedSave = nil
                #if DEBUG && canImport(DeveloperToolsSupport)
                    if let previewTimer { tasks.append(previewTimer) }
                    previewTimer = nil
                #endif
                return tasks
            }
        }
    #endif
#endif
