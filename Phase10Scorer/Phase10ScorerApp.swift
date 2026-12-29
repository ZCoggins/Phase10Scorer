import SwiftUI

@main
struct Phase10ScorerApp: App {
    @State private var store = GameStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
        }
    }
}

struct RootView: View {
    @Environment(GameStore.self) private var store

    var body: some View {
        Group {
            if store.activeGame != nil {
                GameDashboardView()
            } else {
                SetupView()
            }
        }
        .animation(.easeInOut(duration: 0.22), value: store.activeGame != nil)
    }
}
