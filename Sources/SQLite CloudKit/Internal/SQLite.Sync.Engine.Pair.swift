#if CloudKit
    #if canImport(CloudKit)
        package import SQLite_SQL

        extension SQLite.Sync.Engine {
            /// The private and the shared CloudKit engines, once the engine has made them.
            package struct Pair {
                private let rawValue: (private: any SyncEngineProtocol, shared: any SyncEngineProtocol)?
                init() {
                    rawValue = nil
                }
                init(private: some SyncEngineProtocol, shared: some SyncEngineProtocol) {
                    rawValue = (`private`, shared)
                }
            }
        }

        extension SQLite.Sync.Engine.Pair {
            var isRunning: Bool {
                rawValue != nil
            }
            package var `private`: (any SyncEngineProtocol)? {
                guard let `private` = rawValue?.private
                else {
                    precondition(!isRunning, "Private sync engine has not been set.")
                    return nil
                }
                return `private`
            }
            package var `shared`: (any SyncEngineProtocol)? {
                guard let `shared` = rawValue?.shared
                else {
                    precondition(!isRunning, "Shared sync engine has not been set.")
                    return nil
                }
                return `shared`
            }
        }
    #endif
#endif
