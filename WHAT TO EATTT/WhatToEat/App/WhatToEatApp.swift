import SwiftData
import SwiftUI
import UIKit

@main
final class WhatToEatApp: ShakeDetector { }

@MainActor
final class WhatToEatSceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let window = ShakeWindow(windowScene: windowScene)
        let rootView = WhatToEatRootView()
            .modelContainer(for: SavedPlace.self)
        window.rootViewController = UIHostingController(rootView: rootView)
        self.window = window
        window.makeKeyAndVisible()
    }
}

@MainActor
private struct WhatToEatRootView: View {
    var body: some View {
        TabView {
            HomeFilterView()
                .tabItem {
                    Label("Explore", systemImage: "sparkles")
                }

            SavedPlacesView()
                .tabItem {
                    Label("Saved", systemImage: "heart")
                }
        }
        .tint(.orange)
    }
}
