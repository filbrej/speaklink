import SwiftUI

struct TabsContainerView: View {
    @EnvironmentObject private var store: Store
    @AppStorage(AppStorageKeys.showOnboardingPaywall) private var showOnboardingPaywall = false
    @State private var isPresentingPaywall = false

    var body: some View {
        TabView {
            PhrasesScreen()
                .tabItem {
                    Label("Quick Speak", systemImage: "waveform.circle.fill")
                }

            CustomPhraseEntryScreen()
                .tabItem {
                    Label("Type", systemImage: "keyboard.fill")
                }

            DrawingScreen()
                .tabItem {
                    Label("Draw", systemImage: "pencil.tip.crop.circle")
                }

            SettingsScreen()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(Theme.accent)
        .task {
            try? await Task.sleep(for: .seconds(2))
            await ReviewManager.requestReview()
        }
        .task {
            await presentOnboardingPaywallIfNeeded()
        }
        .fullScreenCover(isPresented: $isPresentingPaywall) {
            SubscriptionScreen(showsFreeVersionOption: true)
                .environmentObject(store)
        }
    }

    private func presentOnboardingPaywallIfNeeded() async {
        guard showOnboardingPaywall else { return }
        showOnboardingPaywall = false

        await store.fetchActiveTransactions()
        guard !store.isSubscribed() else { return }
        isPresentingPaywall = true
    }
}

#Preview {
    TabsContainerView()
        .environmentObject(Store())
}
