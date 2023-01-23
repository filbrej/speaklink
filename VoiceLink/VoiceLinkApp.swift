//
//  VoiceLinkApp.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

@main
struct VoiceLinkApp: App {
    var body: some Scene {
        WindowGroup {
            VoiceOptionsGridScreen().environmentObject(VoiceOptionsGridViewModel())
        }
    }
}
