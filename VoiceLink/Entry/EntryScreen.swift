//
//  EntryScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 10/30/23.
//

import SwiftUI
import AVKit

struct EntryScreen: View {
    
    @State private var enteredText: String = ""
    @FocusState private var fieldIsFocused: Bool
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .center, spacing: 12) {
                Spacer()
                
                Text("Enter a word or phrase that you'd like to say to others.")
                    .font(.system(size: 24, weight: .bold))
                TextField(
                    "\"You look great today\"",
                    text: $enteredText,
                    axis: .vertical
                )
                .textFieldStyle(.roundedBorder)
                .focused($fieldIsFocused)
                .padding(.horizontal, 32)
                .lineLimit(5, reservesSpace: true)
                
                Button("Speak") {
                    speak(text: enteredText)
                }
                .font(.headline)
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .disabled(enteredText.isEmpty)
                .background(Color.blue)
                .foregroundStyle(.white)
                .clipShape(.capsule)
                Spacer()
            }
            .navigationTitle("Custom Entry")
            .onTapGesture {
                fieldIsFocused = false
            }
            .scrollDismissesKeyboard(.immediately)
        }
    }
    
    private func speak(text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = .init(language: "en-US")
        
        let synthesizer = AVSpeechSynthesizer()
        synthesizer.speak(utterance)
    }
}

#Preview {
    EntryScreen()
}
