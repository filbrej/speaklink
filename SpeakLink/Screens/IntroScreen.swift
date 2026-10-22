//
//  IntroScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 3/11/25.
//

import AVKit
import SwiftUI

// MARK: - Pages

private enum IntroPage: Int, CaseIterable, Identifiable {
    case welcome, quickSpeak, typeAndDraw, personalize

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .welcome: "Your voice, one tap away"
        case .quickSpeak: "Say it in a tap"
        case .typeAndDraw: "Type it, show it, draw it"
        case .personalize: "Make it sound like you"
        }
    }

    var subtitle: String {
        switch self {
        case .welcome:
            "SpeakLink speaks out loud for you, so you can be heard when talking isn't an option."
        case .quickSpeak:
            "Ready-made phrases for everyday moments, sorted so you can find them fast."
        case .typeAndDraw:
            "Type anything and have it spoken, show it in giant text, or sketch what words can't say."
        case .personalize:
            "Pick a speaking speed that feels right. You can change this any time in Settings."
        }
    }

    var symbol: String {
        switch self {
        case .welcome: "waveform"
        case .quickSpeak: "hand.tap.fill"
        case .typeAndDraw: "keyboard.fill"
        case .personalize: "slider.horizontal.3"
        }
    }

    var colors: [Color] {
        switch self {
        case .welcome: [Theme.accent, Theme.accent]
        case .quickSpeak: [PhraseCategory.feeling.cardColor, PhraseCategory.feeling.cardColor]
        case .typeAndDraw: [PhraseCategory.question.cardColor, PhraseCategory.request.cardColor]
        case .personalize: [PhraseCategory.response.cardColor, PhraseCategory.response.cardColor]
        }
    }

    /// Small symbols orbiting the hero illustration
    var satellites: [(symbol: String, color: Color)] {
        switch self {
        case .welcome:
            [("hand.wave.fill", PhraseCategory.greeting.cardColor),
             ("heart.fill", PhraseCategory.feeling.cardColor),
             ("questionmark.bubble.fill", PhraseCategory.question.cardColor)]
        case .quickSpeak:
            [("star.fill", .yellow),
             ("bookmark.fill", PhraseCategory.request.cardColor),
             ("bubble.left.fill", PhraseCategory.greeting.cardColor)]
        case .typeAndDraw:
            [("textformat.size", PhraseCategory.response.cardColor),
             ("pencil.tip", PhraseCategory.feeling.cardColor),
             ("speaker.wave.2.fill", PhraseCategory.greeting.cardColor)]
        case .personalize:
            [("tortoise.fill", PhraseCategory.greeting.cardColor),
             ("hare.fill", PhraseCategory.feeling.cardColor),
             ("person.wave.2.fill", PhraseCategory.request.cardColor)]
        }
    }

    var isLast: Bool { self == IntroPage.allCases.last }
}

// MARK: - Speech

/// Owns the onboarding's synthesizer and publishes whether it is speaking
private final class IntroSpeaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var isSpeaking = false
    private let synthesizer = AVSpeechSynthesizer()
    // Callbacks for a replaced utterance arrive late, so only the current one may reset the state
    private var currentUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = SpeechManager.utterance(for: text, allowCustomVoice: false)
        currentUtterance = utterance
        synthesizer.speak(utterance)
        isSpeaking = true
    }

    func stop() {
        currentUtterance = nil
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.utteranceEnded(utterance) }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.utteranceEnded(utterance) }
    }

    private func utteranceEnded(_ utterance: AVSpeechUtterance) {
        guard utterance === currentUtterance else { return }
        currentUtterance = nil
        isSpeaking = false
    }
}

// MARK: - Screen

struct IntroScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage(AppStorageKeys.hasSeenIntro) var hasSeenIntro = false
    @AppStorage(AppStorageKeys.speechSpeed) private var speechSpeed = 0.5
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true

    @StateObject private var speaker = IntroSpeaker()
    @State private var page: IntroPage = .welcome

    private let welcomeSample = "Hello! I'm SpeakLink. I can speak for you whenever you need me."
    private let speedSample = "This is how fast I will speak. Does this sound right?"

    var body: some View {
        VStack(spacing: 0) {
            topBar

            TabView(selection: $page) {
                ForEach(IntroPage.allCases) { item in
                    pageView(for: item)
                        .tag(item)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            bottomBar
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: page) { _, _ in hapticsEnabled }
        .onChange(of: page) {
            speaker.stop()
        }
        .onDisappear {
            speaker.stop()
        }
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack {
            Spacer()
            if !page.isLast {
                Button("Skip") {
                    finish()
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .accessibilityHint("Skips the introduction")
            }
        }
        .padding(.horizontal)
        .frame(minHeight: 44)
    }

    private var bottomBar: some View {
        VStack(spacing: Theme.spacing) {
            PageIndicator(current: page, colors: page.colors)

            Button {
                advance()
            } label: {
                Label(page.isLast ? "Get started" : "Continue",
                      systemImage: page.isLast ? "checkmark" : "arrow.right")
                    .labelStyle(TrailingIconLabelStyle())
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityHint(page.isLast ? "Finishes the introduction" : "Shows the next page")
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: Pages

    private func pageView(for item: IntroPage) -> some View {
        ScrollView {
            VStack(spacing: 28) {
                HeroIllustration(page: item, isActive: page == item, reduceMotion: reduceMotion)
                    .padding(.top, 8)

                VStack(spacing: 10) {
                    Text(item.title)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)

                    Text(item.subtitle)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .fixedSize(horizontal: false, vertical: true)

                pageContent(for: item)
            }
            .frame(maxWidth: 560)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
    }

    @ViewBuilder
    private func pageContent(for item: IntroPage) -> some View {
        switch item {
        case .welcome:
            welcomeContent
        case .quickSpeak:
            VStack(spacing: 12) {
                CategoryChips()
                FeatureRow(
                    symbol: "square.grid.2x2.fill",
                    color: PhraseCategory.greeting.cardColor,
                    title: "Quick Speak",
                    detail: "Greetings, feelings, requests, questions and replies, one tap each."
                )
                FeatureRow(
                    symbol: "bookmark.fill",
                    color: PhraseCategory.request.cardColor,
                    title: "My Phrases",
                    detail: "Save the things you say most, like names, needs or your coffee order."
                )
            }
        case .typeAndDraw:
            VStack(spacing: 12) {
                FeatureRow(
                    symbol: "keyboard.fill",
                    color: PhraseCategory.question.cardColor,
                    title: "Type",
                    detail: "Write anything and SpeakLink reads it out loud."
                )
                FeatureRow(
                    symbol: "textformat.size",
                    color: PhraseCategory.response.cardColor,
                    title: "Show",
                    detail: "Flip to big text so people nearby can read your message."
                )
                FeatureRow(
                    symbol: "pencil.tip",
                    color: PhraseCategory.feeling.cardColor,
                    title: "Draw",
                    detail: "Sketch a picture, point to it, or just doodle."
                )
            }
        case .personalize:
            speedContent
        }
    }

    private var welcomeContent: some View {
        VStack(spacing: 14) {
            Button {
                toggleSpeech(welcomeSample)
            } label: {
                Label(speaker.isSpeaking ? "Stop" : "Tap to hear me",
                      systemImage: speaker.isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(PrimaryButtonStyle(gradient: LinearGradient(
                colors: IntroPage.welcome.colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )))
            .accessibilityLabel(speaker.isSpeaking ? "Stop speaking" : "Hear a sample")
            .accessibilityHint("Speaks a short sample sentence out loud")

            Label("Can't hear it? Turn your volume up and switch off silent mode.",
                  systemImage: "speaker.slash")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var speedContent: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Speaking speed")
                        .font(.headline)
                    Spacer()
                    Text(speedDescription)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }

                Slider(value: $speechSpeed, in: 0...1, step: 0.05) {
                    Text("Speaking speed")
                } minimumValueLabel: {
                    Image(systemName: "tortoise.fill")
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Slower")
                } maximumValueLabel: {
                    Image(systemName: "hare.fill")
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Faster")
                }
                .tint(Theme.accent)
                .accessibilityValue("\(speedDescription), \(Int(speechSpeed * 200)) percent")
                .onChange(of: speechSpeed) {
                    speaker.stop()
                }

                HStack(spacing: 8) {
                    SpeedPreset(title: "Slow", value: 0.35, selection: $speechSpeed)
                    SpeedPreset(title: "Normal", value: 0.5, selection: $speechSpeed)
                    SpeedPreset(title: "Fast", value: 0.6, selection: $speechSpeed)
                }
            }
            .cardStyle()

            Button {
                toggleSpeech(speedSample)
            } label: {
                Label(speaker.isSpeaking ? "Stop" : "Preview speed",
                      systemImage: speaker.isSpeaking ? "stop.fill" : "play.fill")
                    .contentTransition(.symbolEffect(.replace))
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: Theme.smallCornerRadius))
            .tint(Theme.accent)
            .accessibilityLabel(speaker.isSpeaking ? "Stop preview" : "Preview speed")
            .accessibilityHint("Speaks a sample sentence at the selected speed")

            Text("Voices, pitch and display options are in Settings.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var speedDescription: String {
        switch speechSpeed {
        case ..<0.4: "Slow"
        case ..<0.55: "Normal"
        default: "Fast"
        }
    }

    // MARK: Actions

    private func toggleSpeech(_ text: String) {
        if speaker.isSpeaking {
            speaker.stop()
        } else {
            speaker.speak(text)
        }
    }

    private func advance() {
        guard let next = IntroPage(rawValue: page.rawValue + 1) else {
            finish()
            return
        }
        withAnimation(reduceMotion ? nil : .spring(duration: 0.45)) {
            page = next
        }
    }

    /// Ends onboarding and goes straight into the app. Pro is offered later, only when
    /// someone taps a locked feature, so nobody meets a sales screen before their first phrase.
    private func finish() {
        speaker.stop()
        hasSeenIntro = true
    }
}

// MARK: - Subviews

/// Big gradient disc with a hero symbol and small orbiting category symbols
private struct HeroIllustration: View {
    let page: IntroPage
    let isActive: Bool
    let reduceMotion: Bool

    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 190

    var body: some View {
        let diameter = min(size, 280)
        let gradient = LinearGradient(colors: page.colors, startPoint: .topLeading, endPoint: .bottomTrailing)

        ZStack {
            Circle()
                .fill(gradient.opacity(0.15))
                .frame(width: diameter * 1.25, height: diameter * 1.25)

            Circle()
                .fill(gradient)
                .frame(width: diameter * 0.78, height: diameter * 0.78)
                .shadow(color: page.colors.first?.opacity(0.35) ?? .clear, radius: 18, y: 8)

            heroSymbol
                .font(.system(size: diameter * 0.32, weight: .semibold))
                .foregroundStyle(.white)

            ForEach(Array(page.satellites.enumerated()), id: \.offset) { index, satellite in
                let angle = Angle.degrees(Double(index) * 120 - 60)
                let radius = diameter * 0.56
                Image(systemName: satellite.symbol)
                    .font(.system(size: diameter * 0.12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: diameter * 0.26, height: diameter * 0.26)
                    .background(satellite.color.gradient, in: Circle())
                    .overlay(Circle().stroke(Color(.systemGroupedBackground), lineWidth: 4))
                    .offset(x: cos(angle.radians) * radius, y: sin(angle.radians) * radius)
                    .scaleEffect(isActive || reduceMotion ? 1 : 0.6)
                    .opacity(isActive || reduceMotion ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.4).delay(0.1 + Double(index) * 0.08),
                        value: isActive
                    )
            }
        }
        .frame(width: diameter * 1.4, height: diameter * 1.35)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var heroSymbol: some View {
        let image = Image(systemName: page.symbol)
        if reduceMotion {
            image
        } else if page == .welcome {
            image.symbolEffect(.variableColor.iterative, options: .repeating, isActive: isActive)
        } else {
            image.symbolEffect(.bounce, value: isActive)
        }
    }
}

/// Short sample of the phrase categories in their card colors
private struct CategoryChips: View {
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { chips }
            VStack(spacing: 6) {
                HStack(spacing: 6) { ForEach(PhraseCategory.allCases.prefix(3), id: \.self, content: chip) }
                HStack(spacing: 6) { ForEach(PhraseCategory.allCases.dropFirst(3), id: \.self, content: chip) }
            }
        }
        .padding(.bottom, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Categories: " + PhraseCategory.allCases.map(\.title).joined(separator: ", "))
    }

    private var chips: some View {
        ForEach(PhraseCategory.allCases, id: \.self, content: chip)
    }

    private func chip(_ category: PhraseCategory) -> some View {
        Text(category.title)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .foregroundStyle(category.cardColor)
            .background(category.cardColor.opacity(0.15), in: Capsule())
            .fixedSize()
    }
}

private struct FeatureRow: View {
    let symbol: String
    let color: Color
    let title: String
    let detail: String

    @ScaledMetric(relativeTo: .headline) private var iconSize: CGFloat = 44

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: iconSize, height: iconSize)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

private struct SpeedPreset: View {
    let title: String
    let value: Double
    @Binding var selection: Double

    private var isSelected: Bool { abs(selection - value) < 0.001 }

    var body: some View {
        Button {
            selection = value
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(isSelected ? .white : .primary)
                .background(
                    isSelected ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color(.tertiarySystemFill)),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title) speed")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct PageIndicator: View {
    let current: IntroPage
    let colors: [Color]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(IntroPage.allCases) { item in
                Capsule()
                    .fill(item == current
                          ? AnyShapeStyle(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                          : AnyShapeStyle(Color(.tertiaryLabel)))
                    .frame(width: item == current ? 24 : 8, height: 8)
            }
        }
        .animation(.spring(duration: 0.35), value: current)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page \(current.rawValue + 1) of \(IntroPage.allCases.count)")
    }
}

/// Puts the icon after the title (e.g. "Continue →")
private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.title
            configuration.icon
        }
    }
}

#Preview {
    IntroScreen()
        .environmentObject(Store())
}
