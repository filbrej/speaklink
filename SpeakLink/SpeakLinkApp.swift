//
//  SpeakLinkApp.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI
import TipKit
import PencilKit

@main
struct SpeakLinkApp: App {

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = Store()
    @AppStorage(AppStorageKeys.hasSeenIntro) private var hasSeenIntro = false
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                if hasSeenIntro {
                    tabsView
                } else {
                    introView
                }
            }
            .animation(.easeInOut(duration: 0.5), value: hasSeenIntro)
            .task {
                await store.fetchProducts()
                await store.fetchActiveTransactions()
            }
            .modifier(ColorSchemeModifier(colorScheme: colorScheme))
        }
    }
    
    private var introView: some View {
        IntroScreen()
            .environmentObject(store)
            .transition(.opacity)
    }
    
    private var tabsView: some View {
        TabsContainerView()
            .environmentObject(store)
            .task(id: scenePhase) {
                if scenePhase == .active {
                    Task.detached {
                        try? await Task.sleep(for: .seconds(1))
                        await store.fetchActiveTransactions()
                    }
                }
                
                try? Tips.configure([
                    .displayFrequency(.immediate),
                    .datastoreLocation(.applicationDefault)
                ])
            }
            .transition(.opacity)
    }
}
