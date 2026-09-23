//
//  TabContainerView.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct TabsContainerView: View {
    var body: some View {
        TabView {
            PhrasesScreen()
                .tabItem {
                    Label("Quick Speak", systemImage: "bubble.left.and.waveform.fill")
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
        .tint(.mint)
        .task {
            try? await Task.sleep(for: .seconds(2))
            await ReviewManager.requestReview()
        }
    }
}

#Preview {
    TabsContainerView()
}
