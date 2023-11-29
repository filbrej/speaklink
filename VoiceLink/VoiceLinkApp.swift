//
//  VoiceLinkApp.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

@main
struct VoiceLinkApp: App {
    @StateObject private var store = TipStore()

    var body: some Scene {
        WindowGroup {
            TabContainerView().environmentObject(store)
        }
    }
}
