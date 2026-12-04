import CloudKit
import SQLiteData
import SwiftUI

@main
struct CloudKitDemoApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @Dependency(\.context) var context

    init() {
        if context == .live {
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

class AppDelegate: UIResponder, UIApplicationDelegate, ObservableObject {
}

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    @Dependency(\.defaultSyncEngine) var syncEngine
    var window: UIWindow?
}

extension CloudKitDemoApp {

    var body: some Scene {
        WindowGroup {
            if context == .live {
                NavigationStack {
                    CountersListView()
                }
            }
        }
    }
}

extension AppDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

extension SceneDelegate {

    func windowScene(
        _ windowScene: UIWindowScene,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        _ = Task {
            try await syncEngine.acceptShare(metadata: cloudKitShareMetadata)
        }
    }

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let cloudKitShareMetadata = connectionOptions.cloudKitShareMetadata
        else { return }
        _ = Task {
            try await syncEngine.acceptShare(metadata: cloudKitShareMetadata)
        }
    }
}
