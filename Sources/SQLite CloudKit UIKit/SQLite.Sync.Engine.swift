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
                // SAFETY: the token is only handed back to the center that made it, which is thread-safe.
                nonisolated(unsafe) let token = center.addObserver(
                    forName: UIApplication.willResignActiveNotification,
                    object: nil,
                    queue: nil
                ) { [weak self] _ in
                    _ = Task { @MainActor [weak self] in
                        let identifier = UIApplication.shared.beginBackgroundTask()
                        defer { UIApplication.shared.endBackgroundTask(identifier) }
                        do throws(SQLite.Sync.Engine.Error) {
                            try await self?.send()
                        } catch {
                            self?.surface(error)
                        }
                    }
                }
                observer.withLock { end in
                    end?()
                    end = { center.removeObserver(unsafe token) }
                }
            }
        }
    #endif
#endif
