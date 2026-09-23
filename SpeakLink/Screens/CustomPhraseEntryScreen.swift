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
    @State private var showSubscriptionOverlay = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var store: Store
    private let speechManager = SpeechManager()
    
    private let maxCharacterCount = 200
    private var remainingCharacters: Int {
        maxCharacterCount - enteredText.count
    }
    
    private var isTextValid: Bool {
        !enteredText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var phrasesRemainingToday: Int {
        let usedToday = UserDefaults.standard.integer(forKey: AppStorageKeys.customPhrasesUsedToday)
        let lastUsageDate = UserDefaults.standard.object(forKey: AppStorageKeys.lastCustomPhraseDate) as? Date ?? Date.distantPast
        
        // Reset counter if it's a new day
        if !Calendar.current.isDateInToday(lastUsageDate) {
            return Constants.amountOfFreePhrases
        }
        
        return max(0, Constants.amountOfFreePhrases - usedToday)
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
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Say exactly what you need", systemImage: "text.bubble.fill")
                            .font(dynamicTypeSize >= .xxLarge ? .title : .title2)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
                        Text("Type a message, then tap Speak to read it aloud.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, dynamicPadding)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    
                    VStack(alignment: .leading, spacing: dynamicPadding * 0.5) {
                        textField
                        
                        HStack {
                            Text("\(remainingCharacters) characters remaining")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.leading, 4)
                                .accessibilityLabel("\(remainingCharacters) characters remaining out of \(maxCharacterCount)")
                            
                            Spacer()
                            
                            if !store.isSubscribed() {
                                Text("\(phrasesRemainingToday) of \(Constants.amountOfFreePhrases) phrases remaining today")
                                    .multilineTextAlignment(.trailing)
                                    .font(.caption)
                                    .foregroundStyle(phrasesRemainingToday == 0 ? .red : .secondary)
                                    .padding(.trailing, 4)
                                    .accessibilityLabel("\(phrasesRemainingToday) of \(Constants.amountOfFreePhrases) phrases remaining today")
                            }
                        }
                    }
                    .padding(.horizontal, dynamicPadding)
                    
                    speakButton
                }
                .padding(.vertical, dynamicPadding * 1.25)
            }
            .scrollDisabled(dynamicTypeSize < .xLarge)
            .contentShape(Rectangle())
            .onTapGesture {
                isFocused = false
            }
            .navigationTitle("Type to Speak")
            .navigationBarTitleDisplayMode(.large)
            .scrollDismissesKeyboard(.immediately)
            .onChange(of: enteredText) {
                if enteredText.count > maxCharacterCount {
                    enteredText = String(enteredText.prefix(maxCharacterCount))
                }
            }
            .premiumFeatureOverlay(
                for: .unlimitedCustomPhrases,
                isPresented: $showSubscriptionOverlay
            ) {
                showSubscriptionOverlay = false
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
            "Type your message here…",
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
                    
                    Text(isSpeaking ? "Speaking…" : "Speak Aloud")
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .contentTransition(.numericText())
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
    
    private func checkDailyLimit() {
        let currentDate = Date()
        let lastUsageDate = UserDefaults.standard.object(forKey: AppStorageKeys.lastCustomPhraseDate) as? Date ?? Date.distantPast
        
        // Reset counter if it's a new day
        if !Calendar.current.isDateInToday(lastUsageDate) {
            UserDefaults.standard.set(1, forKey: AppStorageKeys.customPhrasesUsedToday)
        } else {
            let currentCount = UserDefaults.standard.integer(forKey: AppStorageKeys.customPhrasesUsedToday)
            UserDefaults.standard.set(currentCount + 1, forKey: AppStorageKeys.customPhrasesUsedToday)
        }
        
        // Update last usage date
        UserDefaults.standard.set(currentDate, forKey: AppStorageKeys.lastCustomPhraseDate)
    }
    
    private func speak(text: String) {
        // Check if the user has reached their limit and needs to upgrade
        if store.isFeatureLocked(.unlimitedCustomPhrases) {
            showSubscriptionOverlay = true
            return
        }
        
        // Track usage if not subscribed
        if !store.isSubscribed() {
            checkDailyLimit()
        }
        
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
        .environmentObject(Store())
}
