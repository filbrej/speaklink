//
//  TabContainerView.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct TabContainerView: View {
    var body: some View {
        TabView {
            PhrasesScreen()
                .tabItem {
                    Label("Phrases", systemImage: "square.grid.3x3")
                }
            
            EntryScreen()
                .tabItem {
                    Label("Custom", systemImage: "keyboard")
                }
            
            SettingsScreen()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

struct TabContainerView_Previews: PreviewProvider {
    static var previews: some View {
        TabContainerView()
    }
}
