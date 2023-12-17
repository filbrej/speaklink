//
//  TabContainerView.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct TabsContainerView: View {
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject private var store: TipsStore

    var body: some View {
        TabView {
            PhrasesScreen()
                .tabItem {
                    Label("Phrases", systemImage: "square.grid.3x3")
                }
            
            CustomPhraseEntryScreen()
                .tabItem {
                    Label("Custom", systemImage: "keyboard")
                }

            SettingsScreen()
                .tabItem {
                    Label("Settings", systemImage: "gear")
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
