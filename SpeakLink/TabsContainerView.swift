//
//  TabContainerView.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct TabsContainerView: View {
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        TabView {
            PhrasesScreen()
                .tabItem {
                    Label("Phrases", systemImage: "square.grid.3x3.fill")
                }
            
            CustomPhraseEntryScreen()
                .tabItem {
                    Label("Custom", systemImage: "keyboard.fill")
                }
            
            DrawingScreen()
                .tabItem {
                    Label("Drawing", systemImage: "pencil.tip")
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
