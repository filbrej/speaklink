//
//  SpeakLinkApp.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI
import TipKit

@main
struct SpeakLinkApp: App {

    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var store = Store()
    
    var body: some Scene {
        WindowGroup {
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
        }
    }
}
