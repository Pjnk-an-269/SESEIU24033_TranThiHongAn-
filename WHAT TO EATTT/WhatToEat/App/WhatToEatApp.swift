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
        do {
            // SavedPlace is intentionally unchanged; SwiftData can automatically migrate
            // this additive schema while retaining existing favorite records.
            let modelContainer = try ModelContainer(for: SavedPlace.self, Food.self, DailyLog.self, UserProfile.self)
            let rootView = WhatToEatRootView()
                .modelContainer(modelContainer)
            window.rootViewController = UIHostingController(rootView: rootView)
        } catch {
            window.rootViewController = UIHostingController(
                rootView: DataStoreUnavailableView(message: error.localizedDescription)
            )
        }
        self.window = window
        window.makeKeyAndVisible()
    }
}

@MainActor
private struct WhatToEatRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]

    @State private var hasPreparedStore = false
    @State private var seedError: String?

    var body: some View {
        Group {
            if let seedError {
                ContentUnavailableView {
                    Label("Meal catalog unavailable", systemImage: "fork.knife.circle")
                } description: {
                    Text(seedError)
                } actions: {
                    Button("Try again", action: prepareStore)
                        .buttonStyle(.borderedProminent)
                }
            } else if !hasPreparedStore {
                ProgressView("Preparing your meal ideas…")
            } else if profiles.contains(where: \.hasValidMeasurements) {
                mainTabs
            } else {
                UserProfileSetupView(profile: profiles.first)
            }
        }
        .task {
            prepareStore()
        }
    }

    private var mainTabs: some View {
        TabView {
            HomeFilterView()
                .tabItem { Label("Explore", systemImage: "sparkles") }

            SavedPlacesView()
                .tabItem { Label("Saved", systemImage: "heart") }

            DailyNutritionView()
                .tabItem { Label("My Nutrition", systemImage: "chart.bar.xaxis") }
        }
        .tint(.orange)
    }

    private func prepareStore() {
        do {
            try FoodSeedData.seedIfNeeded(in: modelContext)
            seedError = nil
            hasPreparedStore = true
        } catch {
            seedError = "The food catalog couldn't be prepared. Your saved restaurants and logs have not been erased. \(error.localizedDescription)"
        }
    }
}

private struct DataStoreUnavailableView: View {
    let message: String

    var body: some View {
        ContentUnavailableView(
            "Your saved data couldn't be opened",
            systemImage: "externaldrive.badge.exclamationmark",
            description: Text("WhatToEat did not erase or replace the existing store. Please restart the app after resolving the storage issue. \(message)")
        )
    }
}
