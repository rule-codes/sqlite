#if SQL && CloudKit
    #if canImport(UIKit) && os(iOS)
        public import SQLite_CloudKit
        public import SQLite_SQL
        public import UIKit

        extension SQLite.Sync.Engine {
            public func send(onResignActive center: NotificationCenter = .default) {
                send(on: UIApplication.willResignActiveNotification, of: center) {
                    let identifier = UIApplication.shared.beginBackgroundTask()
                    return { UIApplication.shared.endBackgroundTask(identifier) }
                }
            }
        }
    #endif
#endif
