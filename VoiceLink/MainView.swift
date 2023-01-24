//
//  MainView.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/23/23.
//

import SwiftUI

struct MainView: View {
    var body: some View {
        TabView {
            VoiceOptionsGridScreen()
                .environmentObject(VoiceOptionsGridViewModel())
                .tabItem {
                    Label("Speech Options", systemImage: "square.grid.3x3")
                }
            
            Text("Custom text")
                .tabItem {
                    Label("Custom Input", systemImage: "rectangle.and.pencil.and.ellipsis")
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

struct MainView_Previews: PreviewProvider {
    static var previews: some View {
        MainView()
    }
}
