//
//  PhrasesScreen.swift
//  SpeakLink
//
//  Created by Filip Brej on 1/22/23.
//

import SwiftUI
import TipKit
import AVKit

struct PhrasesScreen: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var store: Store

    @AppStorage(AppStorageKeys.phraseTileSize) private var tileSizeRaw = PhraseTileSize.regular.rawValue
    @AppStorage(AppStorageKeys.hapticsEnabled) private var hapticsEnabled = true

    @StateObject private var speaker = PhraseSpeaker()

    @State private var searchText = ""
    @State private var favoritePhrases = Set<Phrase>()
    @State private var savedPhrases = [String]()
    @State private var selectedCategory: PhraseCategory?
    @State private var showingFavoritesOnly = false
    @State private var upsellFeature: PremiumFeature?
    @State private var shownText: ShownText?
    @State private var tapFeedback = 0
    @State private var favoriteFeedback = 0

    private let phraseTip = PhraseButtonTip()

    // MARK: - Derived data

    private var tileSize: PhraseTileSize {
        PhraseTileSize(rawValue: tileSizeRaw) ?? .regular
    }

    private var trimmedSearchText: String {
        searchText.trimmingCharacters(in: .whitespaces)
    }

    private var isSearching: Bool {
        !trimmedSearchText.isEmpty
    }

    private var filteredPhrases: [Phrase] {
        var result = Phrase.allCases

        if isSearching {
            let query = trimmedSearchText
            result = result.filter {
                $0.textToSpeak.localizedStandardContains(query) ||
                $0.displayText.localizedStandardContains(query)
            }
        }

        if showingFavoritesOnly {
            result = result.filter { favoritePhrases.contains($0) }
        }

        return result
    }

    private var filteredSavedPhrases: [String] {
        guard isSearching else { return savedPhrases }
        let query = trimmedSearchText
        return savedPhrases.filter { $0.localizedStandardContains(query) }
    }

    /// Filtered phrases for each category that has any, honoring the chip selection
    private var visiblePhrasesByCategory: [(category: PhraseCategory, phrases: [Phrase])] {
        let grouped = Dictionary(grouping: filteredPhrases, by: \.category)
        return PhraseCategory.allCases.compactMap { category in
            guard selectedCategory == nil || selectedCategory == category,
                  let phrases = grouped[category] else { return nil }
            return (category, phrases)
        }
    }

    /// My Phrases shows on the unfiltered view and while searching
    private var showsMyPhrases: Bool {
        !showingFavoritesOnly && selectedCategory == nil && (!isSearching || !filteredSavedPhrases.isEmpty)
    }

    private var hasNoResults: Bool {
        visiblePhrasesByCategory.isEmpty && !showsMyPhrases
    }

    private var columns: [GridItem] {
        let scale: CGFloat = dynamicTypeSize >= .accessibility1 ? 1.5 : (dynamicTypeSize >= .xxLarge ? 1.25 : 1)
        let regularBoost: CGFloat = horizontalSizeClass == .regular ? 1.15 : 1
        return [GridItem(.adaptive(minimum: tileSize.minimumWidth * scale * regularBoost), spacing: 12)]
    }

    private var allowCustomVoice: Bool {
        !store.isFeatureLocked(.voiceCustomization)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28, pinnedViews: [.sectionHeaders]) {
                    Section {
                        TipView(phraseTip)
                            .tipBackground(Color(.secondarySystemGroupedBackground))

                        if hasNoResults {
                            emptyState
                        } else {
                            if showsMyPhrases {
                                myPhrasesSection
                            }

                            ForEach(visiblePhrasesByCategory, id: \.category) { section in
                                categorySection(section.category, phrases: section.phrases)
                            }
                        }
                    } header: {
                        chipBar
                    }
                }
                .padding(.horizontal, Theme.spacing)
                .padding(.bottom, 32)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Quick Speak")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    helpButton
                }
            }
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "What would you like to say?"
            )
            .onChange(of: searchText) { _, newValue in
                if !newValue.isEmpty {
                    selectedCategory = nil
                }
            }
        }
        .premiumFeatureOverlay(
            for: upsellFeature ?? .favorites,
            isPresented: Binding(
                get: { upsellFeature != nil },
                set: { if !$0 { upsellFeature = nil } }
            )
        ) {
            upsellFeature = nil
        }
        .fullScreenCover(item: $shownText) { item in
            ShowModeView(text: item.text) {
                speaker.speak(item.text, as: .shown(item.text), allowCustomVoice: allowCustomVoice)
            }
        }
        .fullScreenCover(isPresented: Binding(
            get: { speaker.isEmergencyActive },
            set: { if !$0 { speaker.stopEmergency() } }
        )) {
            EmergencyView {
                speaker.stopEmergency()
            }
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: tapFeedback) { _, _ in hapticsEnabled }
        .sensoryFeedback(.selection, trigger: favoriteFeedback) { _, _ in hapticsEnabled }
        .sensoryFeedback(.warning, trigger: speaker.isEmergencyActive) { _, newValue in hapticsEnabled && newValue }
        .onAppear(perform: reloadStoredPhrases)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { reloadStoredPhrases() }
        }
    }

    // MARK: - Header

    private var helpButton: some View {
        Button {
            speaker.startEmergency(allowCustomVoice: allowCustomVoice)
        } label: {
            Label("I need help", systemImage: "exclamationmark.bubble.fill")
                .labelStyle(.titleAndIcon)
                .font(.subheadline.weight(.bold))
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(.red)
        .accessibilityLabel("I need help")
        .accessibilityHint("Repeats \"\(PhraseSpeaker.emergencyText)\" out loud until you stop it")
    }

    private var chipBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(
                    title: "All",
                    systemImage: "square.grid.2x2.fill",
                    color: Theme.accent,
                    isSelected: selectedCategory == nil && !showingFavoritesOnly
                ) {
                    selectedCategory = nil
                    showingFavoritesOnly = false
                }

                FilterChip(
                    title: "Favorites",
                    systemImage: showingFavoritesOnly ? "star.fill" : "star",
                    color: Theme.accent,
                    isSelected: showingFavoritesOnly,
                    showsPremiumBadge: store.isFeatureLocked(.favorites)
                ) {
                    if store.isFeatureLocked(.favorites) {
                        upsellFeature = .favorites
                        return
                    }
                    showingFavoritesOnly.toggle()
                    if showingFavoritesOnly {
                        selectedCategory = nil
                    }
                }

                ForEach(PhraseCategory.allCases, id: \.self) { category in
                    FilterChip(
                        title: category.title,
                        systemImage: selectedCategory == category ? "checkmark" : nil,
                        color: category.cardColor,
                        isSelected: selectedCategory == category
                    ) {
                        toggleCategory(category)
                    }
                    .disabled(showingFavoritesOnly)
                    .opacity(showingFavoritesOnly ? 0.45 : 1)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.spacing)
        }
        .defaultScrollAnchor(.leading)
        .padding(.horizontal, -Theme.spacing)
        .background(Color(.systemGroupedBackground))
        .sensoryFeedback(.selection, trigger: selectedCategory) { _, _ in hapticsEnabled }
        .sensoryFeedback(.selection, trigger: showingFavoritesOnly) { _, _ in hapticsEnabled }
    }

    // MARK: - My Phrases

    private var myPhrasesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                SectionTitle(title: "My Phrases", color: Theme.accent)

                Spacer()

                // Only mention the free limit once it matters
                if !store.isSubscribed() && !savedPhrases.isEmpty {
                    Button {
                        upsellFeature = .savedPhrases
                    } label: {
                        HStack(spacing: 6) {
                            Text("\(savedPhrases.count) of \(Constants.amountOfFreeSavedPhrases) saved")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(savedPhrases.count) of \(Constants.amountOfFreeSavedPhrases) free phrases saved")
                    .accessibilityHint("Shows how to save unlimited phrases with SpeakLink Pro")
                }
            }

            if savedPhrases.isEmpty {
                MyPhrasesEmptyCard()
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 12) {
                    ForEach(filteredSavedPhrases, id: \.self) { text in
                        SavedPhraseRow(
                            text: text,
                            isSpeaking: speaker.speaking == .saved(text)
                        ) {
                            tapFeedback += 1
                            speaker.speak(text, as: .saved(text), allowCustomVoice: allowCustomVoice)
                        }
                        .contextMenu {
                            Button {
                                speaker.speak(text, as: .saved(text), allowCustomVoice: allowCustomVoice)
                            } label: {
                                Label("Speak", systemImage: "speaker.wave.2.fill")
                            }
                            Button {
                                shownText = ShownText(text: text)
                            } label: {
                                Label("Show Full Screen", systemImage: "textformat.size")
                            }
                            Divider()
                            Button(role: .destructive) {
                                removeSavedPhrase(text)
                            } label: {
                                Label("Remove from My Phrases", systemImage: "trash")
                            }
                        }
                        .accessibilityAction(named: "Show full screen") {
                            shownText = ShownText(text: text)
                        }
                        .accessibilityAction(named: "Remove from My Phrases") {
                            removeSavedPhrase(text)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Categories

    private func categorySection(_ category: PhraseCategory, phrases: [Phrase]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: category.title, color: category.cardColor)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(phrases, id: \.self) { phrase in
                    PhraseTile(
                        phrase: phrase,
                        tileSize: tileSize,
                        isSpeaking: speaker.speaking == .phrase(phrase),
                        isFavorite: favoritePhrases.contains(phrase),
                        isFavoritesLocked: store.isFeatureLocked(.favorites),
                        speakAction: { speak(phrase) },
                        favoriteAction: { toggleFavorite(phrase) },
                        showAction: { shownText = ShownText(text: phrase.textToSpeak) }
                    )
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(
                showingFavoritesOnly ? "No Favorites Yet" : "No Phrases Found",
                systemImage: showingFavoritesOnly ? "star" : "magnifyingglass"
            )
        } description: {
            Text(
                showingFavoritesOnly
                    ? "Tap the star on a phrase to keep it handy here."
                    : "Try a different search, or type exactly what you want to say in the Type tab."
            )
        } actions: {
            Button("Show All Phrases") {
                searchText = ""
                selectedCategory = nil
                showingFavoritesOnly = false
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    // MARK: - Actions

    private func reloadStoredPhrases() {
        favoritePhrases = UserDefaults.standard.loadFavoritePhrases()
        savedPhrases = UserDefaults.standard.loadSavedPhrases()
    }

    private func speak(_ phrase: Phrase) {
        tapFeedback += 1
        speaker.speak(phrase.textToSpeak, as: .phrase(phrase), allowCustomVoice: allowCustomVoice)
        phraseTip.invalidate(reason: .actionPerformed)
    }

    private func toggleCategory(_ category: PhraseCategory) {
        withAnimation(.spring(duration: 0.3)) {
            // One category at a time; tapping the selected one again shows all
            selectedCategory = selectedCategory == category ? nil : category
        }
    }

    private func toggleFavorite(_ phrase: Phrase) {
        if store.isFeatureLocked(.favorites) {
            upsellFeature = .favorites
            return
        }

        favoriteFeedback += 1
        withAnimation(.spring(duration: 0.3)) {
            if favoritePhrases.contains(phrase) {
                favoritePhrases.remove(phrase)
                if favoritePhrases.isEmpty && showingFavoritesOnly {
                    showingFavoritesOnly = false
                }
            } else {
                favoritePhrases.insert(phrase)
            }
        }
        UserDefaults.standard.saveFavoritePhrases(favoritePhrases)
    }

    private func removeSavedPhrase(_ text: String) {
        withAnimation(.spring(duration: 0.3)) {
            savedPhrases.removeAll { $0 == text }
        }
        UserDefaults.standard.saveSavedPhrases(savedPhrases)
    }
}

// MARK: - Speech

/// Owns the screen's synthesizer, tracks what is speaking and runs the repeating help call.
@MainActor
private final class PhraseSpeaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    enum Item: Hashable {
        case phrase(Phrase)
        case saved(String)
        case shown(String)
        case emergency
    }

    static let emergencyText = "I need help, please come here."

    @Published private(set) var speaking: Item?
    @Published private(set) var isEmergencyActive = false

    private let synthesizer = AVSpeechSynthesizer()
    private var currentUtterance: ObjectIdentifier?
    private var repeatTask: Task<Void, Never>?
    private var allowCustomVoice = false

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Speaks `text`. Tapping the item that is already speaking stops it.
    func speak(_ text: String, as item: Item, allowCustomVoice: Bool) {
        if isEmergencyActive { stopEmergency() }

        if speaking == item && synthesizer.isSpeaking {
            stop()
            return
        }

        synthesizer.stopSpeaking(at: .immediate)
        let utterance = SpeechManager.utterance(for: text, allowCustomVoice: allowCustomVoice)
        currentUtterance = ObjectIdentifier(utterance)
        withAnimation(.spring(duration: 0.3)) { speaking = item }
        synthesizer.speak(utterance)
    }

    func stop() {
        currentUtterance = nil
        synthesizer.stopSpeaking(at: .immediate)
        withAnimation(.spring(duration: 0.3)) { speaking = nil }
    }

    // MARK: Emergency

    func startEmergency(allowCustomVoice: Bool) {
        guard !isEmergencyActive else { return }
        self.allowCustomVoice = allowCustomVoice
        stop()
        isEmergencyActive = true
        UIApplication.shared.isIdleTimerDisabled = true

        // Play through the silent switch and over other audio so people nearby hear it
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)

        speakEmergency()
    }

    func stopEmergency() {
        guard isEmergencyActive else { return }
        isEmergencyActive = false
        repeatTask?.cancel()
        repeatTask = nil
        stop()
        UIApplication.shared.isIdleTimerDisabled = false

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        try? AVAudioSession.sharedInstance().setCategory(.soloAmbient)
    }

    private func speakEmergency() {
        guard isEmergencyActive else { return }
        let utterance = SpeechManager.utterance(for: Self.emergencyText, allowCustomVoice: allowCustomVoice)
        utterance.volume = 1.0
        currentUtterance = ObjectIdentifier(utterance)
        speaking = .emergency
        synthesizer.speak(utterance)
    }

    private func utteranceEnded(_ id: ObjectIdentifier) {
        guard id == currentUtterance else { return }

        if isEmergencyActive {
            repeatTask?.cancel()
            repeatTask = Task { [weak self] in
                try? await Task.sleep(for: .seconds(1.2))
                guard !Task.isCancelled else { return }
                self?.speakEmergency()
            }
        } else {
            currentUtterance = nil
            withAnimation(.spring(duration: 0.3)) { speaking = nil }
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.utteranceEnded(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.utteranceEnded(id) }
    }
}

private struct ShownText: Identifiable {
    let id = UUID()
    let text: String
}

// MARK: - Section title

private struct SectionTitle: View {
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Capsule()
                .fill(color)
                .frame(width: 4, height: 20)
            Text(title)
                .font(.title2.weight(.bold))
                .fontDesign(.rounded)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Filter chip

private struct FilterChip: View {
    let title: String
    var systemImage: String?
    let color: Color
    let isSelected: Bool
    var showsPremiumBadge = false
    let action: () -> Void

    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.3)) { action() }
        } label: {
            HStack(spacing: 6) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .fontWeight(.bold)
                }
                Text(title)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                if showsPremiumBadge {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.body)
            .foregroundStyle(.primary)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background {
                Capsule(style: .continuous)
                    .fill(isSelected ? color.opacity(0.25) : Color(.secondarySystemGroupedBackground))
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(isSelected ? color : Color(.separator).opacity(0.6), lineWidth: isSelected ? 1.5 : 1)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(showsPremiumBadge ? "\(title), premium feature" : title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(isSelected ? "Selected filter" : "Filters the phrases")
    }
}

// MARK: - Phrase tile

private struct PhraseTile: View {
    let phrase: Phrase
    let tileSize: PhraseTileSize
    let isSpeaking: Bool
    let isFavorite: Bool
    let isFavoritesLocked: Bool
    let speakAction: () -> Void
    let favoriteAction: () -> Void
    let showAction: () -> Void

    @ScaledMetric(relativeTo: .title3) private var heightScale: CGFloat = 1

    private var minHeight: CGFloat {
        let base: CGFloat = switch tileSize {
        case .compact: 96
        case .regular: 124
        case .large: 164
        }
        return base * min(heightScale, 1.8)
    }

    private var textFont: Font {
        switch tileSize {
        case .compact: .headline
        case .regular: .title3
        case .large: .title
        }
    }

    var body: some View {
        Button(action: speakAction) {
            VStack(alignment: .leading, spacing: 8) {
                SpeakingIndicator(isSpeaking: isSpeaking, color: phrase.category.cardColor)
                    .padding(.trailing, 40) // room for the star

                Spacer(minLength: 4)

                Text(phrase.displayText)
                    .font(textFont.weight(.bold))
                    .fontDesign(.rounded)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(.primary)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                            .fill(phrase.category.cardColor.opacity(isSpeaking ? 0.28 : 0.14))
                    }
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(phrase.category.cardColor.opacity(isSpeaking ? 1 : 0.3), lineWidth: isSpeaking ? 2.5 : 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
        .buttonStyle(TilePressStyle())
        .animation(.easeInOut(duration: 0.2), value: isSpeaking)
        .overlay(alignment: .topTrailing) {
            favoriteButton
        }
        .contextMenu {
            Button(action: speakAction) {
                Label("Speak", systemImage: "speaker.wave.2.fill")
            }
            Button(action: showAction) {
                Label("Show Full Screen", systemImage: "textformat.size")
            }
            Button(action: favoriteAction) {
                Label(
                    isFavorite ? "Remove from Favorites" : (isFavoritesLocked ? "Add to Favorites (Pro)" : "Add to Favorites"),
                    systemImage: isFavorite ? "star.slash" : "star"
                )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(phrase.displayText)
        .accessibilityValue(isSpeaking ? "Speaking" : (isFavorite ? "Favorite" : ""))
        .accessibilityHint("Double tap to say \"\(phrase.textToSpeak)\"")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, speakAction)
        .accessibilityAction(named: "Show full screen", showAction)
        .accessibilityAction(named: isFavorite ? "Remove from favorites" : "Add to favorites", favoriteAction)
    }

    private var favoriteButton: some View {
        Button(action: favoriteAction) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.title3.weight(.semibold))
                .foregroundStyle(isFavorite ? AnyShapeStyle(phrase.category.cardColor) : AnyShapeStyle(.tertiary))
                .symbolEffect(.bounce, value: isFavorite)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(4)
    }
}

/// Small waveform badge on each tile that animates while the phrase is spoken
private struct SpeakingIndicator: View {
    let isSpeaking: Bool
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "waveform")
                .symbolEffect(.variableColor.iterative, options: .repeating, isActive: isSpeaking)
            if isSpeaking {
                Text("Speaking")
                    .font(.caption.weight(.bold))
                    .transition(.opacity.combined(with: .move(edge: .leading)))
            }
        }
        .font(.subheadline.weight(.bold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .foregroundStyle(color)
        .background(color.opacity(isSpeaking ? 0.2 : 0.1), in: Capsule())
        .accessibilityHidden(true)
    }
}

private struct TilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - My Phrases rows

private struct SavedPhraseRow: View {
    let text: String
    let isSpeaking: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: isSpeaking ? "waveform" : "text.bubble.fill")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .symbolEffect(.variableColor.iterative, options: .repeating, isActive: isSpeaking)
                    .frame(width: 44, height: 44)
                    .background(Theme.accent.opacity(0.14), in: Circle())

                Text(text)
                    .font(.title3.weight(.semibold))
                    .fontDesign(.rounded)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .cardStyle(padding: 14)
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Theme.accent, lineWidth: isSpeaking ? 3 : 0)
            }
            .contentShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
        .buttonStyle(TilePressStyle())
        .animation(.spring(duration: 0.3), value: isSpeaking)
        .accessibilityLabel(text)
        .accessibilityValue(isSpeaking ? "Speaking" : "")
        .accessibilityHint("Double tap to speak this phrase")
    }
}

private struct MyPhrasesEmptyCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "square.and.pencil")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 48, height: 48)
                .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Your own phrases live here")
                    .font(.headline)
                Text("Type something you say often in the Type tab and save it. It will show up here, ready to speak with one tap.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Show mode

/// Shows a phrase in huge text so someone can read it in a noisy room
private struct ShowModeView: View {
    let text: String
    let speakAction: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)

            Text(text)
                .font(.system(size: 120, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.1)
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityAddTraits(.isHeader)

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Label("Done", systemImage: "xmark")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 56)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.roundedRectangle(radius: Theme.smallCornerRadius))
                .tint(.secondary)

                Button(action: speakAction) {
                    Label("Speak", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
            .frame(maxWidth: 600)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}

// MARK: - Emergency

/// Full-screen alert state shown while the help call repeats
private struct EmergencyView: View {
    let stopAction: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        ZStack {
            Color.red.ignoresSafeArea()

            if !reduceMotion {
                Circle()
                    .fill(.white.opacity(0.18))
                    .frame(width: 320, height: 320)
                    .scaleEffect(pulse ? 2.4 : 0.6)
                    .opacity(pulse ? 0 : 1)
            }

            VStack(spacing: 28) {
                Spacer()

                Image(systemName: "exclamationmark.bubble.fill")
                    .font(.system(size: 72, weight: .bold))
                    .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
                    .accessibilityHidden(true)

                Text(PhraseSpeaker.emergencyText)
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .minimumScaleFactor(0.3)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)

                Spacer()

                Button(action: stopAction) {
                    Label("Stop", systemImage: "stop.fill")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.red)
                        .frame(maxWidth: 420, minHeight: 64)
                        .background(.white, in: Capsule())
                }
                .buttonStyle(TilePressStyle())
                .padding(.horizontal, 24)
                .accessibilityHint("Stops the help call")

                Text("Tap anywhere to stop")
                    .font(.headline)
                    .opacity(0.85)
                    .padding(.bottom, 24)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.white)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: stopAction)
        .accessibilityAction(.escape, stopAction)
        .statusBarHidden()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                pulse = true
            }
        }
    }
}

#Preview {
    PhrasesScreen()
        .environmentObject(Store())
}
