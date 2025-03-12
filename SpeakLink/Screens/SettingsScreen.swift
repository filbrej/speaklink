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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    @AppStorage(AppStorageKeys.speechSpeed) var speechSpeed = 0.5
    @AppStorage(AppStorageKeys.appAppearance) var selectedAppearance: AppAppearance = .system
    @State private var previewText = "Hello! This is a preview of the speech speed."
    @State private var isSpeaking = false
    private let synthesizer = AVSpeechSynthesizer()
    @State private var speechDelegate: SpeechDelegate?
    
    private var dynamicPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 16
        case .large, .xLarge:
            return 18
        case .xxLarge, .xxxLarge:
            return 20
        default:
            return 22
        }
    }
    
    private var dynamicSpacing: CGFloat {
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
    
    private var buttonPadding: CGFloat {
        switch dynamicTypeSize {
        case .xSmall, .small, .medium:
            return 8
        case .large, .xLarge:
            return 10
        case .xxLarge, .xxxLarge:
            return 12
        default:
            return 14
        }
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: dynamicSpacing) {
                        HStack {
                            Text("Speech Speed")
                                .font(dynamicTypeSize >= .xxLarge ? .title3.bold() : .headline)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            Text("\(Int(speechSpeed * 200))%")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                        }
                        
                        HStack(spacing: dynamicPadding) {
                            Image(systemName: "tortoise.fill")
                                .foregroundStyle(.secondary)
                                .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                                .accessibilityHidden(true)
                            
                            Slider(value: $speechSpeed)
                                .accessibilityLabel("Speech speed")
                                .accessibilityValue("\(Int(speechSpeed * 200)) percent")
                                .accessibilityHint("Adjust how fast the phrases are spoken")
                            
                            Image(systemName: "hare.fill")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        
                        Button {
                            previewSpeech()
                        } label: {
                            HStack {
                                Image(systemName: isSpeaking ? "stop.fill" : "play.fill")
                                    .contentTransition(.symbolEffect(.replace))
                                    .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                                
                                Text(isSpeaking ? "Stop Preview" : "Preview Speed")
                                    .contentTransition(.numericText())
                                    .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, buttonPadding)
                        }
                        .buttonStyle(.bordered)
                        .tint(isSpeaking ? .red : .mint)
                        .accessibilityLabel(isSpeaking ? "Stop preview" : "Preview speech speed")
                        .accessibilityHint(isSpeaking ? "Stop the current speech preview" : "Listen to a speech sample at the current speed")
                    }
                    .padding(.vertical, dynamicPadding * 0.5)
                } footer: {
                    Text("Adjust how fast the phrases are spoken. You can preview the speed using the button above.")
                        .font(dynamicTypeSize >= .xxLarge ? .callout : .caption)
                        .fixedSize(horizontal: false, vertical: true)
                }
                
                Section {
                    ForEach(AppAppearance.allCases) { appearance in
                        Button {
                            withAnimation(.spring(duration: 0.3)) {
                                selectedAppearance = appearance
                            }
                        } label: {
                            HStack {
                                Label {
                                    Text(appearance.title)
                                        .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                                } icon: {
                                    Image(systemName: appearance.iconName)
                                        .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                                }
                                .foregroundStyle(.primary)
                                
                                Spacer()
                                
                                if appearance == selectedAppearance {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.mint)
                                        .transition(.scale.combined(with: .opacity))
                                        .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                                }
                            }
                            .padding(.vertical, dynamicTypeSize >= .xxLarge ? buttonPadding * 0.8 : 0)
                        }
                        .accessibilityLabel("\(appearance.title) appearance")
                        .accessibilityValue(appearance == selectedAppearance ? "Selected" : "Not selected")
                        .accessibilityAddTraits(appearance == selectedAppearance ? .isSelected : [])
                    }
                } header: {
                    Text("App Appearance")
                        .font(dynamicTypeSize >= .xxLarge ? .headline : .subheadline)
                } footer: {
                    Text("Choose how the app looks. System will match your device's appearance settings.")
                        .font(dynamicTypeSize >= .xxLarge ? .callout : .caption)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Section {
                    Button {
                        ReviewManager.routeToReview()
                    } label: {
                        Label {
                            Text("Rate SpeakLink")
                                .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
                        } icon: {
                            Image(systemName: "star.fill")
                                .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                        }
                        .foregroundStyle(.primary)
                        .padding(.vertical, dynamicTypeSize >= .xxLarge ? buttonPadding * 0.8 : 0)
                    }
                    .accessibilityHint("Opens App Store to rate this app")
                } footer: {
                    Text("If you're enjoying SpeakLink, please consider leaving a review. It helps others find the app!")
                        .font(dynamicTypeSize >= .xxLarge ? .callout : .caption)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    @MainActor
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
