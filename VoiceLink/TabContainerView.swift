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
            VoiceOptionsGridScreen()
                .tabItem {
                    Label("Speech Options", systemImage: "square.grid.3x3")
                }

            Text("Favorites")
                .tabItem {
                    Label("Favorites", systemImage: "star.bubble.fill")
                }
            
            Text("Settings")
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
