//
//  ContentView.swift
//  VoiceLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI

struct VoiceOptionsGridScreen: View {
    var body: some View {
        VStack {
            Image(systemName: "globe")
                .imageScale(.large)
                .foregroundColor(.accentColor)
            Text("Hello, world!")
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        VoiceOptionsGridScreen()
    }
}

private struct VoiceOptionView: View {
    
    var body: some View {
        Text("Hello")
    }
}
