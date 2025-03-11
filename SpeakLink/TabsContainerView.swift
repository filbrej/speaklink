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
            NavigationStack {
                PhrasesScreen()
            }
            .tabItem {
                Label("Phrases", systemImage: "square.grid.3x3.fill")
            }
            
            NavigationStack {
                CustomPhraseEntryScreen()
            }
            .tabItem {
                Label("Custom", systemImage: "keyboard.fill")
            }
            
            NavigationStack {
                SettingsScreen()
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
        }
        .modifier(ColorSchemeModifier(colorScheme: colorScheme))
        .task {
            try? await Task.sleep(for: .seconds(2))
            ReviewManager.requestReview()
        }
    }
}

#Preview {
    TabsContainerView()
}
