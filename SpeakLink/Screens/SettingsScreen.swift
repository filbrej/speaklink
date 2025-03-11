//
//  SettingsScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit

struct SettingsScreen: View {
    private let speechManager = SpeechManager()
    
    @AppStorage(AppStorageKeys.speechSpeed) var speechSpeed = 0.5
    @AppStorage(AppStorageKeys.appAppearance) var selectedAppearance: AppAppearance = .system
    @State private var previewText = "Hello! This is a preview of the speech speed."
    @State private var isSpeaking = false
    private let synthesizer = AVSpeechSynthesizer()
    @State private var speechDelegate: SpeechDelegate?
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Speech Speed")
                                .font(.headline)
                            Spacer()
                            Text("\(Int(speechSpeed * 200))%")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        
                        HStack {
                            Image(systemName: "tortoise.fill")
                                .foregroundStyle(.secondary)
                            Slider(value: $speechSpeed)
                            Image(systemName: "hare.fill")
                                .foregroundStyle(.secondary)
                        }
                        
                        Button {
                            previewSpeech()
                        } label: {
                            HStack {
                                Image(systemName: isSpeaking ? "stop.fill" : "play.fill")
                                    .contentTransition(.symbolEffect(.replace))
                                Text(isSpeaking ? "Stop Preview" : "Preview Speed")
                                    .contentTransition(.numericText())
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.bordered)
                        .tint(.mint)
                    }
                } footer: {
                    Text("Adjust how fast the phrases are spoken. You can preview the speed using the button above.")
                }
                
                Section {
                    ForEach(AppAppearance.allCases) { appearance in
                        Button {
                            withAnimation(.spring(duration: 0.3)) {
                                selectedAppearance = appearance
                            }
                        } label: {
                            HStack {
                                Label(
                                    appearance.title,
                                    systemImage: appearance.iconName
                                )
                                .foregroundStyle(.primary)
                                
                                Spacer()
                                
                                if appearance == selectedAppearance {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.mint)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                        }
                    }
                } header: {
                    Text("App Appearance")
                } footer: {
                    Text("Choose how the app looks. System will match your device's appearance settings.")
                }

                Section {
                    Button {
                        ReviewManager.requestReviewManually()
                    } label: {
                        Label("Rate SpeakLink", systemImage: "star.fill")
                            .foregroundStyle(.primary)
                    }
                } footer: {
                    Text("If you're enjoying SpeakLink, please consider leaving a review. It helps others find the app!")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func previewSpeech() {
        guard !isSpeaking else {
            synthesizer.stopSpeaking(at: .immediate)
            isSpeaking = false
            return
        }
        
        let utterance = AVSpeechUtterance(string: previewText)
        utterance.voice = .init(language: "en-US")
        utterance.rate = Float(speechManager.speechSpeed)
        
        withAnimation(.spring) {
            isSpeaking = true
        }
        
        // Create and store delegate before speaking
        speechDelegate = SpeechDelegate(onFinish: {
            withAnimation(.spring) {
                self.isSpeaking = false
            }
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

extension AppAppearance {
    var iconName: String {
        switch self {
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        case .system: "gearshape.fill"
        }
    }
}

#Preview {
    SettingsScreen()
}
