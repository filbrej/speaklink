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
    @FocusState private var isFocused: Bool
    
    private let placeholders: [String] = [
        "You look great today!",
        "How was your day?",
        "Do you need anything?",
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .center, spacing: 12) {
                    Text("Enter a word or phrase that you'd like to say to others.")
                        .font(.system(size: 24, weight: .bold))
                    TextField(
                        placeholders.randomElement() ?? "How's your day going?",
                        text: $enteredText,
                        axis: .vertical
                    )
                    .focused($isFocused)
                    .padding(5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isFocused ? Color.blue : Color.gray)
                    )
                    .padding(.horizontal, 32)
                    .lineLimit(5, reservesSpace: true)
                }.padding(.top, 36)
            }
            .navigationTitle("Custom Entry")
            .onTapGesture {
                isFocused = false
            }
            .scrollDismissesKeyboard(.immediately)
            
            Button("Speak") {
                speak(text: enteredText)
            }
            .font(.largeTitle)
            .padding(.vertical, 4)
            .padding(.horizontal, 96)
            .disabled(enteredText.isEmpty)
            .background(Color.blue)
            .foregroundStyle(.white)
            .clipShape(.buttonBorder)
            .padding(.bottom, 16)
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
