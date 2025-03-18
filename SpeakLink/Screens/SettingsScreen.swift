//
//  SettingsScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 12/5/23.
//

import SwiftUI
import AVKit
import StoreKit

struct SettingsScreen: View {
    private let speechManager = SpeechManager()
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var store: Store
    
    @AppStorage(AppStorageKeys.speechSpeed) var speechSpeed = 0.5
    @AppStorage(AppStorageKeys.appAppearance) var selectedAppearance: AppAppearance = .system
    @State private var previewText = "Hello! This is a preview of the speech speed."
    @State private var isSpeaking = false
    @State private var showSubscriptionScreen = false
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

    // MARK: - View
    var body: some View {
        NavigationStack {
            Form {
                // MARK: Subscription section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Subscription")
                                .font(dynamicTypeSize >= .xxLarge ? .title3.bold() : .headline)
                            
                            Spacer()
                            
                            subscriptionBadge
                        }
                        
                        if case let .subscribed(expirationDate, tier) = store.subscriptionStatus {
                            let text: String = store.hasLifetimeAccess ? "You have lifetime access" : "Your \(tier.displayName) subscription is active"
                            
                            Text(text)
                                .font(dynamicTypeSize >= .xxLarge ? .body : .subheadline)
                                .foregroundStyle(.secondary)
                            
                            if store.isSubscribed() {
                                Text("Renews on \(expirationDate.formatted(date: .abbreviated, time: .omitted))")
                                    .font(dynamicTypeSize >= .xxLarge ? .callout : .caption)
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Text("Upgrade to unlock all premium features")
                                .font(dynamicTypeSize >= .xxLarge ? .body : .subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        if !store.hasLifetimeAccess {
                            manageSubscriptionButton
                        }
                    }
                    .padding(.vertical, dynamicPadding * 0.5)
                } footer: {
                    if store.isSubscribed() {
                        let text = store.hasLifetimeAccess ? "You have lifetime access to all premium features." : "You have full access to all premium features. Manage your subscription in App Store settings."
                        
                        Text(text)
                            .font(dynamicTypeSize >= .xxLarge ? .callout : .caption)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Upgrade to premium to unlock unlimited phrases, advanced drawing tools, and more.")
                            .font(dynamicTypeSize >= .xxLarge ? .callout : .caption)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                
                // MARK: Speed section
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
                
                Picker(selection: $selectedAppearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Label {
                            Text(appearance.title)
                        } icon: {
                            Image(systemName: appearance.iconName)
                        }
                        .tag(appearance)
                    }
                } label: {
                    Text("App Appearance")
                }
                .pickerStyle(.inline)

                // MARK: Review section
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
            .fullScreenCover(isPresented: $showSubscriptionScreen) {
                SubscriptionScreen()
            }
        }
    }

    // MARK: Functions
    private var manageSubscriptionButton: some View {
        Button {
            if case .subscribed = store.subscriptionStatus {
                if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
                    Task {
                        try? await AppStore.showManageSubscriptions(in: scene)
                    }
                }
            } else {
                showSubscriptionScreen = true
            }
        } label: {
            HStack {
                if !store.isSubscribed() {
                    Image(systemName: "star.circle.fill")
                        .imageScale(dynamicTypeSize >= .xxLarge ? .large : .medium)
                }
                
                Text(store.isSubscribed() ? "Manage Subscription" : "Upgrade to Premium")
                    .font(dynamicTypeSize >= .xxLarge ? .title3 : .body)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, buttonPadding)
        }
        .buttonStyle(.bordered)
        .tint(store.isSubscribed() ? .blue : .purple)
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
    
    private var subscriptionBadge: some View {
        Text(store.isSubscribed() ? "Premium" : "Free")
            .font(.caption.bold())
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(store.isSubscribed() ? Color.purple : Color.gray)
            )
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
        .environmentObject(Store())
}
