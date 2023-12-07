//
//  CustomPhraseEntryScreen.swift
//  VoiceLink
//
//  Created by Filip Brej on 10/30/23.
//

import SwiftUI
import AVKit

struct CustomPhraseEntryScreen: View {
    
    @State private var enteredText: String = ""
    @FocusState private var isFocused: Bool
    @Bindable private var volumeManager = VolumeManager()
    private let synthesizer = AVSpeechSynthesizer()
    
    private let speechManager = SpeechManager()

    private let placeholders: [String] = [
        "You look great today!",
        "How was your day?",
        "Do you need anything?",
        "I want to watch a movie"
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .center, spacing: 16) {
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
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                volumeManager.checkDeviceVolume()
            }
            .alert("Check your device's volume level.",
                   isPresented: $volumeManager.shouldPresentLowVolumeAlert,
                   actions: {
                Button("OK") { }
            },
                   message: {
                Text("Your device's volume is a little low, which might make it hard for others to hear what you want to say. Use the volume buttons it adjust it.")
            })
            .onTapGesture {
                isFocused = false
            }
            .scrollDismissesKeyboard(.immediately)
            
            Button {
                speak(text: enteredText)
            } label: {
                Text("Speak")
                    .font(.title)
                    .padding(.horizontal, 96)
                    .disabled(enteredText.isEmpty)
                    .foregroundStyle(.white.opacity(enteredText.isEmpty ? 0.5 : 1.0))
                    .padding()
                    .background(.mint.opacity(enteredText.isEmpty ? 0.7 : 1.0).gradient)
                    .clipShape(.rect(cornerRadius: 8, style: .continuous))
                    .padding(.bottom, 4)
            }
        }
    }
    
    private func speak(text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)
        
        // Prevent phrases overlapping
        guard synthesizer.isSpeaking == false else { return }
        synthesizer.speak(utterance)
    }
}

#Preview {
    CustomPhraseEntryScreen()
}
