//
//  TabContainerView.swift
//  VoiceLink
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
                    Label("Phrases", systemImage: "square.grid.3x3")
                }
                .navigationTitle("Phrases")
            
            EntryScreen()
                .tabItem {
                    Label("Custom", systemImage: "keyboard")
                }
                .navigationTitle("Custom")
            
            SettingsScreen()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .navigationTitle("Settings")
        }
        .navigationBarTitleDisplayMode(.inline)
        .modifier(ColorSchemeModifier(colorScheme: colorScheme))
    }
}

#Preview {
    TabsContainerView()
}
