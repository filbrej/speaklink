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
            Tab("Phrases", systemImage: "square.grid.3x3") {
                PhrasesScreen()
            }
            
            Tab("Custom", systemImage: "keyboard") {
                CustomPhraseEntryScreen()
            }
            
            Tab("Settings", systemImage: "gear") {
                SettingsScreen()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .modifier(ColorSchemeModifier(colorScheme: colorScheme))
        .onAppear {
            ReviewManager.requestReview()
        }
    }
}

#Preview {
    TabsContainerView()
}
