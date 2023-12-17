//
//  SpeakLinkApp.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

@main
struct SpeakLinkApp: App {
    
    @StateObject private var store = TipsStore()

    var body: some Scene {
        WindowGroup {
            TabsContainerView()
                .environmentObject(store)
        }
    }
}
