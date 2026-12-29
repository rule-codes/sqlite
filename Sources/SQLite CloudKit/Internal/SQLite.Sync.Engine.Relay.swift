#if SQL && CloudKit
    #if canImport(CloudKit)
        import Foundation
        import SQLite
        import SQLite_SQL

        extension SQLite.Sync.Engine {
            final class Relay: NSObject, Sendable {
                private let post: AsyncStream<Void>.Continuation

                init(_ post: AsyncStream<Void>.Continuation) {
                    self.post = post
                }
            }
        }

        extension SQLite.Sync.Engine.Relay {

            @objc func receive() {
                post.yield()
            }
        }
    #endif
#endif
