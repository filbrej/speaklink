//
//  CustomPhraseEntryScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 10/30/23.
//

import SwiftUI
import AVKit

struct CustomPhraseEntryScreen: View {
    @State private var enteredText: String = ""
    @FocusState private var isFocused: Bool
    @State private var isSpeaking = false
    @Bindable private var volumeManager = VolumeManager()
    private let synthesizer = AVSpeechSynthesizer()
    private let speechManager = SpeechManager()
    @State private var speechDelegate: SpeechDelegate?
    
    private let maxCharacterCount = 200
    private var remainingCharacters: Int {
        maxCharacterCount - enteredText.count
    }
    
    private var isTextValid: Bool {
        !enteredText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    Text("Enter a word or phrase that you'd like to say to others.")
                        .font(.title2)
                        .fontWeight(.bold)
                        .padding(.horizontal)
                        .multilineTextAlignment(.leading)
                    
                    // Text Input Area
                    VStack(alignment: .leading, spacing: 8) {
                        TextField(
                            "How's your day going?",
                            text: $enteredText,
                            axis: .vertical
                        )
                        .focused($isFocused)
                        .font(.body)
                        .padding()
                        .background {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.systemBackground))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isFocused ? Color.blue : Color(.systemGray4), lineWidth: 1)
                        }
                        .shadow(color: .black.opacity(0.05), radius: 8, y: 4)
                        .lineLimit(5...10)
                        
                        // Character count
                        HStack {
                            Text("\(remainingCharacters) characters remaining")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            
                            Spacer()
                            
                            if isFocused {
                                Button("Done") {
                                    isFocused = false
                                }
                                .font(.caption.bold())
                                .foregroundStyle(.blue)
                            }
                        }
                        .padding(.horizontal, 4)
                    }
                    .padding(.horizontal)
                    
                    // Speak Button
                    VStack {
                        Button {
                            speak(text: enteredText)
                        } label: {
                            HStack(spacing: 8) {
                                if isSpeaking {
                                    Image(systemName: "waveform")
                                        .symbolEffect(.bounce.up.byLayer, value: isSpeaking)
                                }
                                
                                Text(isSpeaking ? "Speaking..." : "Speak")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .font(.title3)
                            .foregroundStyle(.white)
                            .padding()
                            .background {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color.mint.gradient.opacity(isTextValid ? 1 : 0.5))
                            }
                            .shadow(color: .mint.opacity(0.3), radius: 8, y: 4)
                        }
                        .disabled(!isTextValid || isSpeaking)
                        .buttonStyle(.scale)
                        .padding(.horizontal)
                        .padding(.top, 8)
                    }
                }
                .padding(.vertical, 20)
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
            .scrollDismissesKeyboard(.immediately)
            .onChange(of: enteredText) {
                if enteredText.count > maxCharacterCount {
                    enteredText = String(enteredText.prefix(maxCharacterCount))
                }
            }
        }
    }
    
    private func speak(text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)
        
        // Prevent phrases overlapping
        guard synthesizer.isSpeaking == false else { return }
        
        withAnimation(.spring) {
            isSpeaking = true
        }
        
        // Create and store delegate before speaking
        speechDelegate = SpeechDelegate(onFinish: {
            withAnimation(.spring) {
                self.isSpeaking = false
            }
            // Clear delegate reference after use
            self.speechDelegate = nil
        })
        synthesizer.delegate = speechDelegate
        synthesizer.speak(utterance)
    }
}

private class SpeechDelegate: NSObject, AVSpeechSynthesizerDelegate {
    let onFinish: () -> Void
    
    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
        super.init()
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onFinish()
    }
}

#Preview {
    CustomPhraseEntryScreen()
}
