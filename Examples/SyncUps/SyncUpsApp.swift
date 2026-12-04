import SQLiteData
import SwiftUI

@main
struct SyncUpsApp: App {

    init() {
        if !isTesting {
            do {
                try prepareDependencies {
                    try $0.bootstrapDatabase()
                }
            } catch {
                fatalError("\(error)")
            }
        }
    }
}

extension SyncUpsApp {
    static let model = AppModel()

    var body: some Scene {
        WindowGroup {
            if !isTesting {
                AppView(model: Self.model)
            }
        }
    }
}
