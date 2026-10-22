//
//  CustomPhraseEntryScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 10/30/23.
//

import SwiftUI
import AVKit

struct CustomPhraseEntryScreen: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true
    // Observed so the usage meter refreshes whenever the daily counter changes
    @AppStorage(AppStorageKeys.customPhrasesUsedToday) private var customPhrasesUsedToday = 0

    @State private var enteredText: String = ""
    @FocusState private var isFocused: Bool

    @State private var isSpeaking = false
    @State private var synthesizer = AVSpeechSynthesizer()
    @State private var speechDelegate: SpeechDelegate?

    @State private var recentPhrases: [String] = []
    @State private var savedPhrases: [String] = []
    @State private var showAllRecents = false
    @State private var showClearRecentsConfirmation = false

    @State private var showUnlimitedOverlay = false
    @State private var showSavedPhrasesOverlay = false
    @State private var isShowingFullScreen = false

    @State private var toastMessage: String?
    @State private var toastTask: Task<Void, Never>?
    @State private var saveFeedbackTrigger = 0
    @State private var speakFeedbackTrigger = 0

    private let maxCharacterCount = 200
    private let collapsedRecentsCount = 4

    private var trimmedText: String {
        enteredText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isTextValid: Bool {
        !trimmedText.isEmpty
    }

    private var isCurrentTextSaved: Bool {
        savedPhrases.contains { $0.caseInsensitiveCompare(trimmedText) == .orderedSame }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.spacing * 1.25) {
                    QuickInsertChips(onInsert: insert)

                    composerCard

                    actionButtons

                    if let remaining = remainingFreePhrases {
                        UsageMeter(remaining: remaining) {
                            showUnlimitedOverlay = true
                        }
                    }

                    if !recentPhrases.isEmpty {
                        recentsSection
                    }
                }
                .padding(.horizontal, Theme.spacing)
                .padding(.vertical, Theme.spacing)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Type to Speak")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()

                    Button("Done") {
                        isFocused = false
                    }
                    .font(.headline)
                    .accessibilityHint("Hides the keyboard")
                }
            }
            .onChange(of: enteredText) { _, newValue in
                if newValue.count > maxCharacterCount {
                    enteredText = String(newValue.prefix(maxCharacterCount))
                }
            }
            .onAppear(perform: reloadStoredPhrases)
            .overlay(alignment: .bottom) {
                if let toastMessage {
                    ToastView(message: toastMessage)
                        .padding(.bottom, Theme.spacing)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(duration: 0.35), value: toastMessage)
            .sensoryFeedback(.success, trigger: saveFeedbackTrigger) { _, _ in hapticsEnabled }
            .sensoryFeedback(.impact(weight: .medium), trigger: speakFeedbackTrigger) { _, _ in hapticsEnabled }
            .confirmationDialog(
                "Clear recent phrases?",
                isPresented: $showClearRecentsConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Recents", role: .destructive) {
                    UserDefaults.standard.clearPhraseHistory()
                    withAnimation { recentPhrases = [] }
                }
            }
            .fullScreenCover(isPresented: $isShowingFullScreen) {
                ShowTextView(text: trimmedText)
            }
            .premiumFeatureOverlay(
                for: .unlimitedCustomPhrases,
                isPresented: $showUnlimitedOverlay
            ) {
                showUnlimitedOverlay = false
            }
            .premiumFeatureOverlay(
                for: .savedPhrases,
                isPresented: $showSavedPhrasesOverlay
            ) {
                showSavedPhrasesOverlay = false
            }
        }
    }

    // MARK: - Composer

    private var composerCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .topTrailing) {
                TextField(
                    "Type what you want to say…",
                    text: $enteredText,
                    axis: .vertical
                )
                .focused($isFocused)
                .font(.system(.title2, design: .rounded, weight: .medium))
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 3...12 : 4...10)
                .textInputAutocapitalization(.sentences)
                .padding(.trailing, enteredText.isEmpty ? 0 : 36)
                .accessibilityLabel("Message to speak")
                .accessibilityHint("Type a message, then tap Speak")

                if !enteredText.isEmpty {
                    Button {
                        withAnimation(.snappy) { enteredText = "" }
                        isFocused = true
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .offset(x: 10, y: -10)
                    .accessibilityLabel("Clear text")
                    .transition(.scale.combined(with: .opacity))
                }
            }

            HStack(spacing: 8) {
                if isSpeaking {
                    Label("Speaking…", systemImage: "waveform")
                        .symbolEffect(.variableColor.iterative, isActive: isSpeaking)
                        .foregroundStyle(Theme.accent)
                        .transition(.opacity)
                }

                Spacer()

                Text("\(enteredText.count)/\(maxCharacterCount)")
                    .monospacedDigit()
                    .foregroundStyle(enteredText.count >= maxCharacterCount ? .orange : .secondary)
                    .accessibilityLabel("\(maxCharacterCount - enteredText.count) characters remaining")
            }
            .font(.footnote.weight(.medium))
        }
        .cardStyle(padding: 20)
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                .strokeBorder(isFocused ? Theme.accent : Color.clear, lineWidth: 2)
        }
        .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .onTapGesture { isFocused = true }
        .animation(.snappy, value: enteredText.isEmpty)
        .animation(.snappy, value: isFocused)
        .animation(.spring, value: isSpeaking)
    }

    // MARK: - Actions

    private var actionButtons: some View {
        VStack(spacing: 12) {
            speakButton

            HStack(spacing: 12) {
                SecondaryActionButton(
                    title: isCurrentTextSaved ? "Saved" : "Save",
                    systemImage: isCurrentTextSaved ? "bookmark.fill" : "bookmark",
                    showsPremiumBadge: store.isFeatureLocked(.savedPhrases) && !isCurrentTextSaved,
                    action: saveCurrentPhrase
                )
                .disabled(!isTextValid || isCurrentTextSaved)
                .accessibilityLabel(isCurrentTextSaved ? "Already in My Phrases" : "Save to My Phrases")
                .accessibilityHint("Saved phrases appear on the Quick Speak tab")

                SecondaryActionButton(
                    title: "Show",
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    showsPremiumBadge: false
                ) {
                    isFocused = false
                    isShowingFullScreen = true
                }
                .disabled(!isTextValid)
                .accessibilityLabel("Show full screen")
                .accessibilityHint("Displays your message in huge text for someone to read")
            }
        }
    }

    private var speakButton: some View {
        Button {
            if isSpeaking {
                stopSpeaking()
            } else {
                speak(text: trimmedText)
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                    .symbolEffect(.variableColor.iterative, isActive: isSpeaking)
                    .contentTransition(.symbolEffect(.replace))
                Text(isSpeaking ? "Stop" : "Speak")
                    .contentTransition(.interpolate)
            }
            .font(.title2.weight(.bold))
            .padding(.vertical, 8)
        }
        .buttonStyle(PrimaryButtonStyle(gradient: isSpeaking ? Self.stopGradient : Theme.accentGradient))
        .opacity(isTextValid || isSpeaking ? 1 : 0.5)
        .disabled(!isTextValid && !isSpeaking)
        .animation(.spring(duration: 0.3), value: isSpeaking)
        .accessibilityLabel(isSpeaking ? "Stop speaking" : "Speak aloud")
        .accessibilityHint(isTextValid ? "" : "Type a message first")
    }

    private static let stopGradient = LinearGradient(
        colors: [Color(red: 0.76, green: 0.33, blue: 0.30)],
        startPoint: .top,
        endPoint: .bottom
    )

    // MARK: - Recents

    private var recentsSection: some View {
        let visible = showAllRecents ? recentPhrases : Array(recentPhrases.prefix(collapsedRecentsCount))

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Recents", systemImage: "clock.arrow.circlepath")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                Button("Clear") {
                    showClearRecentsConfirmation = true
                }
                .font(.subheadline)
                .frame(minHeight: 44)
                .accessibilityLabel("Clear recent phrases")
            }

            VStack(spacing: 0) {
                ForEach(Array(visible.enumerated()), id: \.element) { index, phrase in
                    if index > 0 {
                        Divider().padding(.leading, 52)
                    }

                    RecentPhraseRow(text: phrase) {
                        withAnimation(.snappy) { enteredText = phrase }
                    }
                    .contextMenu {
                        Button("Use This Phrase", systemImage: "text.cursor") {
                            enteredText = phrase
                        }
                        Button("Save to My Phrases", systemImage: "bookmark") {
                            save(phrase)
                        }
                    }
                }
            }
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
            )

            if recentPhrases.count > collapsedRecentsCount {
                Button(showAllRecents ? "Show Less" : "Show All (\(recentPhrases.count))") {
                    withAnimation(.snappy) { showAllRecents.toggle() }
                }
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
    }

    // MARK: - Helpers

    private var remainingFreePhrases: Int? {
        // Reading the stored counter makes SwiftUI re-evaluate when it changes
        _ = customPhrasesUsedToday
        return store.remainingFreeCustomPhrases()
    }

    private func reloadStoredPhrases() {
        recentPhrases = UserDefaults.standard.loadPhraseHistory()
        savedPhrases = UserDefaults.standard.loadSavedPhrases()
    }

    /// Appends a quick-insert snippet, adding a space when needed
    private func insert(_ snippet: String) {
        var text = enteredText
        if !text.isEmpty, let last = text.last, !last.isWhitespace {
            text += " "
        }
        text += snippet
        enteredText = String(text.prefix(maxCharacterCount))

        // Open-ended starters ("I need…") invite the user to keep typing
        if snippet.hasSuffix(" ") {
            isFocused = true
        }
    }

    private func saveCurrentPhrase() {
        save(trimmedText)
    }

    private func save(_ phrase: String) {
        let phrase = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !phrase.isEmpty else { return }

        var phrases = UserDefaults.standard.loadSavedPhrases()
        if phrases.contains(where: { $0.caseInsensitiveCompare(phrase) == .orderedSame }) {
            showToast("Already in My Phrases")
            return
        }

        if store.isFeatureLocked(.savedPhrases) {
            isFocused = false
            showSavedPhrasesOverlay = true
            return
        }

        phrases.append(phrase)
        UserDefaults.standard.saveSavedPhrases(phrases)
        savedPhrases = phrases
        saveFeedbackTrigger += 1
        showToast("Saved to My Phrases")
    }

    private func showToast(_ message: String) {
        toastTask?.cancel()
        toastMessage = message
        toastTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            toastMessage = nil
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
        guard !text.isEmpty else { return }

        // Prevent phrases overlapping
        guard !synthesizer.isSpeaking else { return }

        // Check if the user has reached their limit and needs to upgrade
        if store.isFeatureLocked(.unlimitedCustomPhrases) {
            isFocused = false
            showUnlimitedOverlay = true
            return
        }

        // Track usage if not subscribed
        if !store.isSubscribed() {
            checkDailyLimit()
        }

        let utterance = SpeechManager.utterance(
            for: text,
            allowCustomVoice: !store.isFeatureLocked(.voiceCustomization)
        )

        withAnimation(.spring) {
            isSpeaking = true
        }
        speakFeedbackTrigger += 1

        speechDelegate = SpeechDelegate(onFinish: {
            withAnimation(.spring) {
                self.isSpeaking = false
            }
        })

        synthesizer.delegate = speechDelegate
        synthesizer.speak(utterance)

        UserDefaults.standard.addToPhraseHistory(text)
        withAnimation(.snappy) {
            recentPhrases = UserDefaults.standard.loadPhraseHistory()
        }
    }

    private func stopSpeaking() {
        // SpeechDelegate only reports finished utterances, so reset the state here
        synthesizer.stopSpeaking(at: .immediate)
        withAnimation(.spring) {
            isSpeaking = false
        }
    }
}

// MARK: - Quick insert chips

private struct QuickInsertChips: View {
    let onInsert: (String) -> Void

    private let chips: [(title: String, insert: String)] = [
        ("Yes", "Yes"),
        ("No", "No"),
        ("Thank you", "Thank you"),
        ("Please", "Please"),
        ("I need…", "I need "),
        ("I want…", "I want "),
        ("Can you…", "Can you ")
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(chips, id: \.title) { chip in
                    Button {
                        onInsert(chip.insert)
                    } label: {
                        Text(chip.title)
                            .font(.body.weight(.semibold))
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                            .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.35), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Insert \(chip.title.replacingOccurrences(of: "…", with: ""))")
                }
            }
            .padding(.horizontal, Theme.spacing)
        }
        .padding(.horizontal, -Theme.spacing)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Quick insert words")
    }
}

// MARK: - Secondary action button

private struct SecondaryActionButton: View {
    let title: String
    let systemImage: String
    let showsPremiumBadge: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                Text(title)
                if showsPremiumBadge {
                    PremiumBadge()
                }
            }
            .font(.headline)
            .foregroundStyle(isEnabled ? Color.primary : Color.secondary)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous)
            )
            .opacity(isEnabled ? 1 : 0.6)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Usage meter

private struct UsageMeter: View {
    let remaining: Int
    let onUpgrade: () -> Void

    var body: some View {
        if remaining > 0 {
            // A quiet note while free phrases remain; no upsell yet
            Label(
                "\(remaining) free typed \(remaining == 1 ? "phrase" : "phrases") left today. Quick Speak is always free.",
                systemImage: "info.circle"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("You've used today's free typed phrases")
                    .font(.subheadline.weight(.semibold))
                Text("You'll get more tomorrow, and Quick Speak and your saved phrases still work. SpeakLink Pro removes the daily limit.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Learn about Pro", action: onUpgrade)
                    .font(.subheadline.weight(.semibold))
                    .tint(Theme.premium)
                    .frame(minHeight: 44)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
    }
}

// MARK: - Recent row

private struct RecentPhraseRow: View {
    let text: String
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Image(systemName: "text.bubble")
                    .foregroundStyle(Theme.accent)
                    .frame(width: 28)

                Text(text)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "arrow.up.left")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, Theme.spacing)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .accessibilityHint("Puts this phrase in the message box")
    }
}

// MARK: - Toast

private struct ToastView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.85), in: Capsule())
            .shadow(color: .black.opacity(0.2), radius: 10, y: 4)
            .accessibilityAddTraits(.updatesFrequently)
            .onAppear {
                AccessibilityNotification.Announcement(message).post()
            }
    }
}

// MARK: - Show mode

/// Full-screen huge text for noisy rooms or hard-of-hearing listeners
private struct ShowTextView: View {
    let text: String

    @Environment(\.dismiss) private var dismiss
    @State private var isInverted = true

    private var foreground: Color { isInverted ? .white : .black }
    private var background: Color { isInverted ? .black : .white }

    var body: some View {
        ZStack {
            background.ignoresSafeArea()

            Text(text)
                .font(.system(size: 160, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.05)
                .multilineTextAlignment(.center)
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 24)
                .padding(.vertical, 80)
                .accessibilityAddTraits(.isStaticText)
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .overlay(alignment: .top) {
            HStack {
                Button {
                    withAnimation(.easeInOut) { isInverted.toggle() }
                } label: {
                    Image(systemName: "circle.lefthalf.filled")
                        .font(.title2)
                        .frame(width: 52, height: 52)
                        .background(foreground.opacity(0.15), in: Circle())
                }
                .accessibilityLabel(isInverted ? "Switch to black on white" : "Switch to white on black")

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.title2.weight(.semibold))
                        .frame(width: 52, height: 52)
                        .background(foreground.opacity(0.15), in: Circle())
                }
                .accessibilityLabel("Close")
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .overlay(alignment: .bottom) {
            Text("Tap anywhere to close")
                .font(.footnote)
                .foregroundStyle(foreground.opacity(0.5))
                .padding(.bottom, 12)
                .accessibilityHidden(true)
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .accessibilityAction(.escape) { dismiss() }
    }
}

#Preview {
    CustomPhraseEntryScreen()
        .environmentObject(Store())
}
