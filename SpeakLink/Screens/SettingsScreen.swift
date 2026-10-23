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
    @EnvironmentObject private var store: Store

    @AppStorage(AppStorageKeys.speechSpeed) private var speechSpeed = 0.5
    @AppStorage(AppStorageKeys.speechPitch) private var speechPitch = 1.0
    @AppStorage(AppStorageKeys.selectedVoiceIdentifier) private var selectedVoiceIdentifier = ""
    @AppStorage(AppStorageKeys.appAppearance) private var selectedAppearance: AppAppearance = .system
    @AppStorage(AppStorageKeys.phraseTileSize) private var tileSize: PhraseTileSize = .regular
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true

    @State private var showSubscriptionScreen = false
    @State private var showManageSubscriptions = false
    @State private var showVoiceUpsell = false
    @State private var showVoicePicker = false
    @State private var showClearHistoryConfirmation = false
    @State private var historyCount = 0
    @State private var historyCleared = false
    @State private var isRestoring = false
    @State private var restoreMessage: String?

    @State private var isSpeaking = false
    @State private var synthesizer = AVSpeechSynthesizer()
    @State private var speechDelegate: SpeechDelegate?

    private let previewText = "Hello! This is how I will sound."
    private let appStoreURL = URL(string: "https://apps.apple.com/app/id6476587035")

    private var voiceLocked: Bool {
        store.isFeatureLocked(.voiceCustomization)
    }

    // MARK: - View
    var body: some View {
        NavigationStack {
            List {
                membershipSection
                voiceSection
                displaySection
                dataSection
                aboutSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .navigationDestination(isPresented: $showVoicePicker) {
                VoicePickerScreen()
            }
            .fullScreenCover(isPresented: $showSubscriptionScreen) {
                SubscriptionScreen()
            }
            .manageSubscriptionsSheet(isPresented: $showManageSubscriptions)
            .confirmationDialog(
                "Clear typed history?",
                isPresented: $showClearHistoryConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear History", role: .destructive) {
                    UserDefaults.standard.clearPhraseHistory()
                    refreshHistoryCount()
                    historyCleared.toggle()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Recently typed phrases will be removed from this device. Your saved phrases and favorites are not affected.")
            }
            .alert(
                "Restore Purchases",
                isPresented: Binding(
                    get: { restoreMessage != nil },
                    set: { if !$0 { restoreMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(restoreMessage ?? "")
            }
            .onAppear(perform: refreshHistoryCount)
            .onDisappear(perform: stopPreview)
            .sensoryFeedback(.selection, trigger: tileSize) { _, _ in hapticsEnabled }
            .sensoryFeedback(.selection, trigger: selectedAppearance) { _, _ in hapticsEnabled }
            .sensoryFeedback(.success, trigger: historyCleared) { _, _ in hapticsEnabled }
        }
        .premiumFeatureOverlay(for: .voiceCustomization, isPresented: $showVoiceUpsell) {
            showVoiceUpsell = false
        }
    }

    // MARK: - Membership
    private var membershipSection: some View {
        Section {
            if store.isSubscribed() {
                ProStatusCard(
                    hasLifetimeAccess: store.hasLifetimeAccess,
                    status: store.subscriptionStatus,
                    onManage: { showManageSubscriptions = true }
                )
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } else {
                ProUpsellRow {
                    showSubscriptionScreen = true
                }
            }

            Button {
                restorePurchases()
            } label: {
                HStack {
                    SettingsIcon(systemName: "arrow.clockwise", color: Theme.accent)
                    Text("Restore Purchases")
                        .foregroundStyle(.primary)
                    Spacer()
                    if isRestoring {
                        ProgressView()
                    }
                }
                .frame(minHeight: 44)
            }
            .disabled(isRestoring)
            .accessibilityHint("Checks the App Store for purchases made with your Apple Account")
        }
    }

    // MARK: - Voice
    private var voiceSection: some View {
        Section {
            // Speed is free for everyone
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SettingsIcon(systemName: "speedometer", color: Theme.accent)
                    Text("Speech Speed")
                    Spacer()
                    Text("\(Int(speechSpeed * 200))%")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }

                HStack(spacing: 12) {
                    Image(systemName: "tortoise.fill")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)

                    Slider(value: $speechSpeed, in: 0...1)
                        .accessibilityLabel("Speech speed")
                        .accessibilityValue("\(Int(speechSpeed * 200)) percent")
                        .accessibilityHint("Adjusts how fast phrases are spoken")

                    Image(systemName: "hare.fill")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, 6)

            // Voice picker (Pro)
            Button {
                if voiceLocked {
                    showVoiceUpsell = true
                } else {
                    showVoicePicker = true
                }
            } label: {
                HStack {
                    SettingsIcon(systemName: "person.wave.2.fill", color: Theme.accent)
                    Text("Voice")
                        .foregroundStyle(.primary)
                    Spacer()
                    if voiceLocked {
                        PremiumBadge()
                    } else {
                        Text(currentVoiceName)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityValue(voiceLocked ? "Locked" : currentVoiceName)
            .accessibilityHint(voiceLocked ? "Premium feature. Opens upgrade options." : "Choose the voice used to speak phrases")

            // Pitch (Pro)
            pitchRow

            // Preview
            Button {
                togglePreview()
            } label: {
                Label {
                    Text(isSpeaking ? "Stop Preview" : "Preview Voice")
                } icon: {
                    Image(systemName: isSpeaking ? "stop.fill" : "play.fill")
                        .contentTransition(.symbolEffect(.replace))
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .tint(isSpeaking ? PhraseCategory.feeling.cardColor : Theme.accent)
            .listRowBackground(Color(.secondarySystemGroupedBackground))
            .padding(.vertical, 4)
            .accessibilityHint(isSpeaking ? "Stops the speech preview" : "Speaks a short sample with your current settings")
        } header: {
            Text("Voice")
        } footer: {
            Text("More voices, including higher quality Enhanced and Premium voices, can be downloaded for free in the iOS Settings app under Accessibility > Spoken Content > Voices.")
        }
    }

    private var pitchRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SettingsIcon(systemName: "waveform", color: Theme.accent)
                Text("Pitch")
                Spacer()
                if voiceLocked {
                    PremiumBadge()
                } else {
                    Text(speechPitch, format: .number.precision(.fractionLength(1)))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    + Text("×").foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 12) {
                Image(systemName: "arrow.down")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                Slider(value: $speechPitch, in: 0.5...2.0, step: 0.1)
                    .disabled(voiceLocked)
                    .accessibilityLabel("Pitch")
                    .accessibilityValue(String(format: "%.1f", speechPitch))
                    .accessibilityHint("Makes the voice higher or lower")

                Image(systemName: "arrow.up")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .opacity(voiceLocked ? 0.5 : 1)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .overlay {
            // Tapping anywhere on the locked row opens the upsell
            if voiceLocked {
                Button {
                    showVoiceUpsell = true
                } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pitch")
                .accessibilityValue("Locked")
                .accessibilityHint("Premium feature. Opens upgrade options.")
            }
        }
    }

    private var currentVoiceName: String {
        guard !selectedVoiceIdentifier.isEmpty,
              let voice = AVSpeechSynthesisVoice(identifier: selectedVoiceIdentifier)
        else { return "Default" }
        return voice.name
    }

    // MARK: - Display
    private var displaySection: some View {
        Section("Display") {
            Picker(selection: $selectedAppearance) {
                ForEach(AppAppearance.allCases) { appearance in
                    Label(appearance.title, systemImage: appearance.iconName)
                        .tag(appearance)
                }
            } label: {
                HStack {
                    SettingsIcon(systemName: "circle.lefthalf.filled", color: Theme.accent)
                    Text("Appearance")
                }
            }
            .pickerStyle(.menu)
            .frame(minHeight: 44)

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SettingsIcon(systemName: "square.grid.2x2.fill", color: Theme.accent)
                    Text("Phrase Tile Size")
                }

                Picker("Phrase Tile Size", selection: $tileSize) {
                    ForEach(PhraseTileSize.allCases) { size in
                        Text(size.title).tag(size)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            .padding(.vertical, 6)

            Toggle(isOn: $hapticsEnabled) {
                HStack {
                    SettingsIcon(systemName: "hand.tap.fill", color: Theme.accent)
                    Text("Haptic Feedback")
                }
            }
            .tint(Theme.accent)
            .frame(minHeight: 44)
            .accessibilityHint("Gentle vibrations when you tap and speak")
        }
    }

    // MARK: - Data
    private var dataSection: some View {
        Section {
            Button(role: .destructive) {
                showClearHistoryConfirmation = true
            } label: {
                HStack {
                    SettingsIcon(systemName: "clock.arrow.circlepath", color: historyCount == 0 ? .gray : Theme.accent)
                    Text("Clear Typed History")
                    Spacer()
                    if historyCount > 0 {
                        Text("\(historyCount)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .frame(minHeight: 44)
            }
            .disabled(historyCount == 0)
            .accessibilityValue(historyCount == 0 ? "No history" : "\(historyCount) phrases")
        } header: {
            Text("Data")
        } footer: {
            Text("Everything you type stays on this device.")
        }
    }

    // MARK: - About
    private var aboutSection: some View {
        Section {
            Button {
                ReviewManager.routeToReview()
            } label: {
                aboutRow(title: "Rate SpeakLink", systemName: "star.fill", color: Theme.accent, external: true)
            }
            .accessibilityHint("Opens the App Store to rate this app")

            if let appStoreURL {
                ShareLink(
                    item: appStoreURL,
                    subject: Text("SpeakLink"),
                    message: Text("SpeakLink speaks phrases aloud for people who can't talk.")
                ) {
                    aboutRow(title: "Share SpeakLink", systemName: "square.and.arrow.up", color: Theme.accent, external: false)
                }
            }

            if let url = URL(string: Constants.privacyPolicy) {
                Link(destination: url) {
                    aboutRow(title: "Privacy Policy", systemName: "hand.raised.fill", color: Theme.accent, external: true)
                }
            }

            if let url = URL(string: Constants.eula) {
                Link(destination: url) {
                    aboutRow(title: "Terms of Use", systemName: "doc.text.fill", color: Theme.accent, external: true)
                }
            }

            HStack {
                SettingsIcon(systemName: "info.circle.fill", color: Theme.accent)
                Text("Version")
                Spacer()
                Text(appVersion)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .frame(minHeight: 44)
            .accessibilityElement(children: .combine)
        } header: {
            Text("About")
        } footer: {
            Text("If SpeakLink helps you, a review helps others find it.")
        }
    }

    private func aboutRow(title: String, systemName: String, color: Color, external: Bool) -> some View {
        HStack {
            SettingsIcon(systemName: systemName, color: color)
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            if external {
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
        return "\(version) (\(build))"
    }

    // MARK: - Functions
    private func refreshHistoryCount() {
        historyCount = UserDefaults.standard.loadPhraseHistory().count
    }

    private func restorePurchases() {
        isRestoring = true
        Task {
            await store.restorePurchases()
            isRestoring = false
            restoreMessage = store.isSubscribed()
                ? "Your SpeakLink Pro access is active."
                : "No previous purchases were found for this Apple Account."
        }
    }

    private func togglePreview() {
        guard !isSpeaking else {
            stopPreview()
            return
        }

        let utterance = SpeechManager.utterance(for: previewText, allowCustomVoice: !voiceLocked)

        withAnimation(.spring) {
            isSpeaking = true
        }

        speechDelegate = SpeechDelegate(onFinish: {
            withAnimation(.spring) {
                isSpeaking = false
            }
        })
        synthesizer.delegate = speechDelegate
        synthesizer.speak(utterance)
    }

    private func stopPreview() {
        synthesizer.stopSpeaking(at: .immediate)
        withAnimation(.spring) {
            isSpeaking = false
        }
    }
}

// MARK: - Settings icon

/// Rounded square icon tile used at the start of each row, like the iOS Settings app
private struct SettingsIcon: View {
    let systemName: String
    let color: Color

    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 30

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .padding(.trailing, 4)
            .accessibilityHidden(true)
    }
}

// MARK: - Membership cards

/// Shown to free users at the top of Settings: an ordinary row, not a banner
private struct ProUpsellRow: View {
    let onSeePlans: () -> Void

    var body: some View {
        Button(action: onSeePlans) {
            HStack(spacing: 12) {
                SettingsIcon(systemName: "sparkles", color: Theme.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("SpeakLink Pro")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Unlimited phrases, more voices, favorites and drawing tools")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows SpeakLink Pro plans and prices")
    }
}

/// Shown to subscribers and lifetime owners
private struct ProStatusCard: View {
    @EnvironmentObject private var store: Store

    let hasLifetimeAccess: Bool
    let status: Store.SubscriptionStatus
    let onManage: () -> Void

    /// nil until StoreKit tells us whether the subscription will renew
    @State private var willAutoRenew: Bool?

    private var detailText: String {
        if hasLifetimeAccess {
            return "Lifetime access. Thank you for your support!"
        }
        guard case let .subscribed(expirationDate, tier) = status else { return "" }
        let date = expirationDate.formatted(date: .long, time: .omitted)
        switch willAutoRenew {
        case .some(false): return "\(tier.displayName) plan. Ends on \(date)."
        case .some(true): return "\(tier.displayName) plan. Renews on \(date)."
        case .none: return "\(tier.displayName) plan. Active until \(date)."
        }
    }

    private var activeTier: SubscriptionTier? {
        if case let .subscribed(_, tier) = status { return tier }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.premiumGradient, in: RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("SpeakLink Pro")
                            .font(.system(.title3, design: .rounded).bold())
                        PremiumBadge()
                            .accessibilityHidden(true)
                    }
                    Text(detailText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)

            // Lifetime owners without a subscription have nothing to manage
            if !hasLifetimeAccess || activeTier != nil {
                Button(action: onManage) {
                    Label("Manage Subscription", systemImage: "creditcard")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.bordered)
                .tint(Theme.premium)
                .accessibilityHint("Change or cancel your plan in the App Store")
            }
        }
        .cardStyle(padding: 20)
        .task(id: activeTier) {
            await loadRenewalState()
        }
    }

    private func loadRenewalState() async {
        guard let tier = activeTier,
              let subscription = store.getProductForTier(tier)?.subscription,
              let statuses = try? await subscription.status
        else {
            willAutoRenew = nil
            return
        }

        // Any verified status for the active product that will renew counts
        let renewalInfos = statuses.compactMap { status -> Product.SubscriptionInfo.RenewalInfo? in
            if case let .verified(info) = status.renewalInfo { return info }
            return nil
        }
        guard !renewalInfos.isEmpty else {
            willAutoRenew = nil
            return
        }
        willAutoRenew = renewalInfos.contains { $0.willAutoRenew }
    }
}

// MARK: - Voice picker (Pro)

private struct VoicePickerScreen: View {
    @EnvironmentObject private var store: Store
    @AppStorage(AppStorageKeys.selectedVoiceIdentifier) private var selectedVoiceIdentifier = ""
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true

    @State private var showAllLanguages = false
    @State private var searchText = ""
    @State private var previewingIdentifier: String?
    @State private var synthesizer = AVSpeechSynthesizer()
    @State private var speechDelegate: SpeechDelegate?

    // Loaded off the main thread when the picker opens: listing voices can block for
    // seconds, and Settings builds this view at launch
    @State private var voices: [AVSpeechSynthesisVoice] = []
    @State private var isLoadingVoices = true
    private let userLanguageCode = Locale.current.language.languageCode?.identifier ?? "en"

    private struct VoiceGroup: Identifiable {
        let id: String
        let title: String
        let voices: [AVSpeechSynthesisVoice]
    }

    /// Voices grouped by language/region, the user's language first
    private var groups: [VoiceGroup] {
        let query = searchText.trimmingCharacters(in: .whitespaces).lowercased()

        let filtered = voices.filter { voice in
            let isUserLanguage = voice.language.hasPrefix(userLanguageCode)
            guard showAllLanguages || isUserLanguage || !query.isEmpty else { return false }
            guard !voice.voiceTraits.contains(.isNoveltyVoice) else { return false }
            guard !query.isEmpty else { return true }
            return voice.name.lowercased().contains(query)
                || languageName(for: voice.language).lowercased().contains(query)
        }

        let byLanguage = Dictionary(grouping: filtered, by: \.language)

        return byLanguage
            .map { language, voices in
                VoiceGroup(
                    id: language,
                    title: languageName(for: language),
                    voices: voices.sorted {
                        if $0.quality != $1.quality { return $0.quality.rawValue > $1.quality.rawValue }
                        return $0.name < $1.name
                    }
                )
            }
            .sorted { lhs, rhs in
                let lhsUser = lhs.id.hasPrefix(userLanguageCode)
                let rhsUser = rhs.id.hasPrefix(userLanguageCode)
                if lhsUser != rhsUser { return lhsUser }
                // The user's exact region comes first within their language
                if lhsUser, rhsUser {
                    let current = Locale.current.identifier(.bcp47)
                    if lhs.id == current { return true }
                    if rhs.id == current { return false }
                }
                return lhs.title < rhs.title
            }
    }

    var body: some View {
        List {
            Section {
                Button {
                    select(nil)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Default")
                                .foregroundStyle(.primary)
                            Text("The standard US English voice")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if selectedVoiceIdentifier.isEmpty {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.tint)
                        }
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityAddTraits(selectedVoiceIdentifier.isEmpty ? .isSelected : [])
            }

            ForEach(groups) { group in
                Section(group.title) {
                    ForEach(group.voices, id: \.identifier) { voice in
                        voiceRow(voice)
                    }
                }
            }

            Section {
                Toggle("Show All Languages", isOn: $showAllLanguages.animation())
                    .tint(Theme.accent)
                    .frame(minHeight: 44)
            } footer: {
                Text("Tap a voice to hear it. To get more voices, open the iOS Settings app and go to Accessibility > Spoken Content > Voices. Enhanced and Premium voices sound more natural and are free to download.")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Voice")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search voices or languages")
        .overlay {
            if isLoadingVoices {
                ProgressView("Loading voices…")
            } else if groups.isEmpty && !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .task {
            voices = await Task.detached(priority: .userInitiated) {
                AVSpeechSynthesisVoice.speechVoices()
            }.value
            isLoadingVoices = false
        }
        .sensoryFeedback(.selection, trigger: selectedVoiceIdentifier) { _, _ in hapticsEnabled }
        .onDisappear {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }

    private func voiceRow(_ voice: AVSpeechSynthesisVoice) -> some View {
        let isSelected = voice.identifier == selectedVoiceIdentifier
        let isPreviewing = voice.identifier == previewingIdentifier

        return Button {
            select(voice)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isPreviewing ? "speaker.wave.2.fill" : "play.circle")
                    .font(.title3)
                    .foregroundStyle(isPreviewing ? Theme.accent : Color.secondary)
                    .symbolEffect(.variableColor.iterative, isActive: isPreviewing)
                    .frame(width: 28)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(voice.name)
                        .foregroundStyle(.primary)
                    if voice.voiceTraits.contains(.isPersonalVoice) {
                        Text("Personal Voice")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                QualityTag(quality: voice.quality)

                Image(systemName: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.tint)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("\(voice.name), \(QualityTag.title(for: voice.quality)) quality")
        .accessibilityHint("Selects this voice and plays a sample")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func select(_ voice: AVSpeechSynthesisVoice?) {
        selectedVoiceIdentifier = voice?.identifier ?? ""
        preview(identifier: voice?.identifier ?? "")
    }

    private func preview(identifier: String) {
        synthesizer.stopSpeaking(at: .immediate)

        // The selection is saved first, so the shared builder picks it up along with speed and pitch
        let utterance = SpeechManager.utterance(
            for: "Hello, this is how I will sound.",
            allowCustomVoice: !store.isFeatureLocked(.voiceCustomization)
        )

        previewingIdentifier = identifier
        speechDelegate = SpeechDelegate(onFinish: {
            if previewingIdentifier == identifier {
                previewingIdentifier = nil
            }
        })
        synthesizer.delegate = speechDelegate
        synthesizer.speak(utterance)
    }

    private func languageName(for code: String) -> String {
        Locale.current.localizedString(forIdentifier: code) ?? code
    }
}

/// Small capsule showing a voice's quality level
private struct QualityTag: View {
    let quality: AVSpeechSynthesisVoiceQuality

    static func title(for quality: AVSpeechSynthesisVoiceQuality) -> String {
        switch quality {
        case .premium: "Premium"
        case .enhanced: "Enhanced"
        default: "Default"
        }
    }

    private var color: Color {
        switch quality {
        case .premium: Theme.accent
        case .enhanced: Theme.accent
        default: .gray
        }
    }

    var body: some View {
        Text(Self.title(for: quality))
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
            .accessibilityHidden(true)
    }
}

extension AppAppearance {
    var iconName: String {
        switch self {
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        case .system: "circle.lefthalf.filled"
        }
    }
}

#Preview {
    SettingsScreen()
        .environmentObject(Store())
}
