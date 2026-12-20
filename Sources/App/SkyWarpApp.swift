import SwiftUI

@main
@MainActor
struct SkyWarpApp: App {
    @StateObject private var app = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .environmentObject(app.tunnel)
                .environmentObject(app.settings)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                app.handleScenePhaseActive()
            }
        }
    }
}
