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
    @State private var synthesizer: AVSpeechSynthesizer?
    @State private var speechDelegate: SpeechDelegate?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let speechManager = SpeechManager()
    
    private let maxCharacterCount = 200
    private var remainingCharacters: Int {
        maxCharacterCount - enteredText.count
    }
    
    private var isTextValid: Bool {
        !enteredText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var dynamicPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 16
        case .large, .xLarge:
            return 20
        case .xxLarge, .xxxLarge:
            return 24
        default:
            return 28
        }
    }
    
    private var titleSpacing: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 24
        case .large, .xLarge:
            return 28
        case .xxLarge, .xxxLarge:
            return 32
        default:
            return 36
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: titleSpacing) {
                    Text("Enter a word or phrase that you'd like to say to others.")
                        .font(dynamicTypeSize >= .xxLarge ? .title : .title2)
                        .fontWeight(.bold)
                        .padding(.horizontal, dynamicPadding)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    
                    VStack(alignment: .leading, spacing: dynamicPadding * 0.5) {
                        textField
                        
                        Text("\(remainingCharacters) characters remaining")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)
                            .accessibilityLabel("\(remainingCharacters) characters remaining out of \(maxCharacterCount)")
                    }
                    .padding(.horizontal, dynamicPadding)
                    
                    speakButton
                }
                .padding(.vertical, dynamicPadding * 1.25)
            }
            .scrollDisabled(dynamicTypeSize < .xLarge)
            .navigationTitle("Custom Entry")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.immediately)
            .onChange(of: enteredText) {
                if enteredText.count > maxCharacterCount {
                    enteredText = String(enteredText.prefix(maxCharacterCount))
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                                                
                Button("Done") {
                    isFocused = false
                }
                .buttonStyle(.plain)
                .font(.headline)
                .padding(.vertical, dynamicTypeSize >= .xxLarge ? 8 : 4)
                .padding(.horizontal, dynamicTypeSize >= .xxLarge ? 12 : 8)
            }
        }
    }
    
    private var textField: some View {
        TextField(
            "How's your day going?",
            text: $enteredText,
            axis: .vertical
        )
        .focused($isFocused)
        .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
        .padding(dynamicPadding)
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
        .accessibilityLabel("Custom phrase text entry")
        .onChange(of: enteredText) { _, newValue in
            if newValue.count > maxCharacterCount {
                enteredText = String(newValue.prefix(maxCharacterCount))
            }
        }
    }
    
    private var speakButton: some View {
        VStack {
            Button {
                speak(text: enteredText)
            } label: {
                HStack(spacing: dynamicPadding * 0.5) {
                    if isSpeaking {
                        Image(systemName: "waveform")
                            .symbolEffect(.bounce.up.byLayer, value: isSpeaking)
                            .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                    }
                    
                    Text(isSpeaking ? "Speaking..." : "Speak")
                        .fontWeight(.semibold)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .font(dynamicTypeSize >= .xxLarge ? .title2 : .title3)
                .foregroundStyle(.white)
                .padding(.vertical, dynamicTypeSize >= .xxLarge ? dynamicPadding * 0.8 : dynamicPadding * 0.6)
                .padding(.horizontal, dynamicPadding)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.mint.gradient.opacity(isTextValid ? 1 : 0.5))
                }
                .shadow(color: .mint.opacity(0.3), radius: 8, y: 4)
            }
            .disabled(!isTextValid || isSpeaking)
            .padding(.horizontal, dynamicPadding)
            .padding(.top, dynamicPadding * 0.5)
            .accessibilityLabel(isSpeaking ? "Currently speaking" : "Speak text")
            .accessibilityHint(isTextValid ? "Tap to speak the entered text" : "Enter text first to enable this button")
            .accessibilityAddTraits(isSpeaking ? .isSelected : [])
        }
    }
    
    private func speak(text: String) {
        if synthesizer == nil {
            synthesizer = AVSpeechSynthesizer()
        }
        
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)
        
        // Prevent phrases overlapping
        guard synthesizer?.isSpeaking == false else { return }
        
        withAnimation(.spring) {
            isSpeaking = true
        }
        
        speechDelegate = SpeechDelegate(onFinish: {
            withAnimation(.spring) {
                self.isSpeaking = false
            }
        })

        synthesizer?.delegate = speechDelegate
        synthesizer?.speak(utterance)
    }
}

#Preview {
    CustomPhraseEntryScreen()
}
