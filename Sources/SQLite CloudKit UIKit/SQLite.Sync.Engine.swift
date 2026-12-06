#if CloudKit
    #if canImport(UIKit) && os(iOS)
        public import SQLite_CloudKit
        public import SQLite_SQL
        public import UIKit
        import Synchronization

        extension SQLite.Sync.Engine {
            /// Sends the pending changes each time the app resigns active, in the background time iOS grants it.
            ///
            /// The engine stops observing when it is released. A second call replaces the first observation.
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
                observer.withLock { end in
                    end?()
                    end = { observation.cancel() }
                }
            }
        }
    #endif
#endif
