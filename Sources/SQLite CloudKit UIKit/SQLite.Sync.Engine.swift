#if CloudKit
    #if canImport(UIKit) && os(iOS)
        public import SQLite_CloudKit
        public import SQLite_SQL
        public import UIKit
        import Synchronization

        extension SQLite.Sync.Engine {
            public func send(onResignActive center: NotificationCenter = .default) {
                let observation = Task { @MainActor [weak self] in
                    for await _ in center.notifications(named: UIApplication.willResignActiveNotification) {
                        let identifier = UIApplication.shared.beginBackgroundTask()
                        do throws(SQLite.Sync.Engine.Error) {
                            try await self?.send()
                        } catch {
                            self?.surface(error)
                        }
                        UIApplication.shared.endBackgroundTask(identifier)
                    }
                }
                let previous = state.withLock { state in
                    defer { state.observer = { observation.cancel() } }
                    return state.observer
                }
                previous?()
            }
        }
    #endif
#endif
